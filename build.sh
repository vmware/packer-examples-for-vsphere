#!/usr/bin/env bash
# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Builds a virtual machine image for VMware vSphere with HashiCorp Packer.
#
# Usage:
#
#   ./build.sh [options] [config_path]
#
# - Each of --os, --dist, --version, and --edition skips its menu. The others are shown as menus.
# - --edition All builds every enabled edition of the version in one Packer run.
# - With --auto-continue, nothing is prompted and the script exits with the Packer exit status. When a
#   build fails, its virtual machine is deleted.
# - config_path defaults to config/ next to this script. Create it with ./config.sh.

set -euo pipefail

# Prints the directory of this script, following symbolic links relative to their directory.
script_dir() {
    local file=$1 dir
    while [[ -L "$file" ]]; do
        dir=$(cd -P -- "$(dirname -- "$file")" && pwd)
        file=$(readlink -- "$file")
        [[ "$file" == /* ]] || file="$dir/$file"
    done
    cd -P -- "$(dirname -- "$file")" && pwd
}

script_path=$(script_dir "$0")
# shellcheck source=scripts/lib/common.sh
source "$script_path/scripts/lib/common.sh"
menu_subtitle="B U I L D"

json_path="$script_path/project.json"
config_path="$script_path/config"

os=""
dist=""
version=""
edition=""
# The edition item that builds every enabled edition.
all_editions="All"
auto_continue=false
debug=false
show_command=false
run_check_dependencies=false
logging_enabled=false
log_file=""
build_status=0

show_help() {
    printf 'Usage: %s [options] [config_path]\n\n' "$(basename -- "$0")"
    printf 'Options:\n'
    printf '  --help, -h, -H       Display the help message.\n'
    printf '  --deps, -d, -D       Check the required dependencies.\n'
    printf '  --json, -j, -J       Specify the project file.\n'
    printf '                       Defaults to project.json next to this script.\n'
    printf '  --os                 Specify the guest operating system (e.g., Linux, Windows).\n'
    printf '  --dist               Specify the distribution (e.g., Ubuntu Server, Windows Server).\n'
    printf '  --version            Specify the version (e.g., 24.04, 2025).\n'
    printf '  --edition            Specify the edition for Windows (e.g., Standard, Datacenter).\n'
    printf '                       All builds every edition of the version.\n'
    printf '  --auto-continue      Build without prompts.\n'
    printf '                       Requires --os, --dist, --version, and --edition for Windows.\n'
    printf '  --show, -s, -S       Display the Packer command for the build.\n'
    printf '  --debug, -b, -B      Run Packer in debug mode.\n\n'
    printf 'config_path:\n'
    printf '  Specify the configuration directory.\n'
    printf '  Defaults to config/ next to this script.\n'
}

positional=()
while (($#)); do
    case "$1" in
    --help | -h | -H)
        show_help
        exit 0
        ;;
    --deps | -d | -D)
        run_check_dependencies=true
        shift
        ;;
    --debug | -b | -B)
        debug=true
        shift
        ;;
    --json | -j | -J)
        require_value "$@"
        json_path=$(absolute_path "$2")
        shift 2
        ;;
    --os)
        require_value "$@"
        os=$2
        shift 2
        ;;
    --dist)
        require_value "$@"
        dist=$2
        shift 2
        ;;
    --version)
        require_value "$@"
        version=$2
        shift 2
        ;;
    --edition)
        require_value "$@"
        edition=$2
        case "$edition" in
        [aA][lL][lL]) edition=$all_editions ;;
        esac
        shift 2
        ;;
    --auto-continue)
        auto_continue=true
        shift
        ;;
    --show | -s | -S)
        show_command=true
        shift
        ;;
    --)
        shift
        positional+=("$@")
        break
        ;;
    -?*)
        usage_error "Invalid option: $1"
        ;;
    *)
        positional+=("$1")
        shift
        ;;
    esac
done

if ((${#positional[@]} > 1)); then
    usage_error "Expected one config_path, got ${#positional[@]}."
elif ((${#positional[@]} == 1)); then
    config_path=$(absolute_path "${positional[0]}")
fi

if ! command -v jq >/dev/null 2>&1; then
    fail "jq is not installed."
fi

if [[ ! -f "$json_path" ]]; then
    fail "Project file not found: $json_path"
fi

if ! jq -e . "$json_path" >/dev/null 2>&1; then
    fail "Project file is not valid JSON: $json_path"
fi

# Set up logging before anything else is reported. A relative logging path is relative to the
# working directory.
if [[ "$(jq -r '.settings.build_logging_enabled // false' "$json_path")" == true ]]; then
    logging_path=$(jq -r '.settings.build_logging_path // ""' "$json_path")
    logging_path=$(absolute_path "${logging_path:-.}")
    log_file="$logging_path/$(jq -r '.settings.build_logging_filename // "build.log"' "$json_path")"
    if mkdir -p -- "$logging_path" && touch -- "$log_file"; then
        logging_enabled=true
        log_message info "Log file: $log_file."
    else
        warn "Warning:" "Logging is disabled. The log file cannot be written: $log_file"
    fi
fi

# Prints the version requirement for a dependency in the project file, such as ">= 1.16.2".
version_requirement() {
    jq -r --arg name "$1" '.dependencies[] | select(.name == $name) | .version_requirement' "$json_path"
}

# Prints the first version number in the output of the command's --version option.
installed_version() {
    { "$1" --version 2>/dev/null || true; } | sed -nE '1s/[^0-9]*([0-9]+(\.[0-9]+)+).*/\1/p'
}

# Succeeds when the installed version meets the requirement, such as ">= 1.16.2" or "== 1.16.2".
meets_requirement() {
    local installed=$1 operator=$2 required=$3
    case "$operator" in
    ">=") [[ "$(printf '%s\n%s\n' "$required" "$installed" | sort -V | sed -n 1p)" == "$required" ]] ;;
    "==") [[ "$installed" == "$required" ]] ;;
    *) return 1 ;;
    esac
}

# Prints the result of a dependency check, and fails when the dependency is missing or too old.
check_command() {
    local cmd=$1 name operator required installed
    name="$(printf '%s' "${cmd:0:1}" | tr '[:lower:]' '[:upper:]')${cmd:1}"
    read -r operator required <<<"$(version_requirement "$cmd")" || true
    if ! command -v "$cmd" >/dev/null 2>&1; then
        printf '%s[✘]%s %s is not installed. %s or later is required.\n' "$color_red" "$color_reset" "$name" "$required"
        return 1
    fi
    installed=$(installed_version "$cmd")
    if [[ -n "$operator" ]] && ! meets_requirement "$installed" "$operator" "$required"; then
        printf '%s[✘]%s %s: %s is installed. %s or later is required.\n' "$color_red" "$color_reset" "$name" "$installed" "$required"
        return 1
    fi
    printf '%s[✔]%s %s: %s is installed. %s or later is required.\n' "$color_green" "$color_reset" "$name" "$installed" "$required"
}

if [[ "$run_check_dependencies" == true ]]; then
    for cmd in packer ansible terraform git gomplate; do
        check_command "$cmd" || true
    done
    printf '\n'
    if [[ "$auto_continue" != true ]]; then
        press_enter
    fi
fi

# Ansible and Packer are required for every build.
for cmd in ansible packer; do
    if ! output=$(check_command "$cmd"); then
        printf '%s\n' "$output" >&2
        exit 1
    fi
done

if [[ ! -d "$config_path" ]]; then
    fail "Configuration directory not found: $config_path. Run ./config.sh to create it."
fi

project_name=$(jq -r '.project.name // ""' "$json_path")
project_version=$(jq -r '.project.version // ""' "$json_path")

# The branch, commit, and tag for the template name and notes. Packer prefers a value from a variables
# file or -var, and a value already in the environment is kept.
if git -C "$script_path" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    : "${PKR_VAR_build_branch=$(git -C "$script_path" symbolic-ref --short -q HEAD || true)}"
    : "${PKR_VAR_build_commit=$(git -C "$script_path" rev-parse --short HEAD 2>/dev/null || true)}"
    : "${PKR_VAR_build_tag=$(git -C "$script_path" describe --tags --always 2>/dev/null || true)}"
    export PKR_VAR_build_branch PKR_VAR_build_commit PKR_VAR_build_tag
fi

# Run from the project root. The builds find the manifests, artifacts, and Ansible from their own
# directory, so this only keeps relative paths in the output the same as before.
cd "$script_path"

list_versions() {
    jq -r --arg os "$os" --arg dist "$dist" \
        "$dist_filter"' | .versions | to_entries[] | select(any(.value[]; (.enabled | tostring) == "true")) | .key' "$json_path" | sort -V -r
}

# Prints the enabled editions of the version, then All when there is more than one.
list_editions() {
    local editions
    editions=$(jq -r --arg os "$os" --arg dist "$dist" --arg version "$version" \
        "$dist_filter"' | .versions[$version] // [] | .[] | .editions[]? | select((.enabled | tostring) == "true") | .edition' "$json_path" | sort -r)
    if [[ -n "$editions" ]]; then
        printf '%s\n' "$editions"
    fi
    if [[ "$editions" == *$'\n'* ]]; then
        printf '%s\n' "$all_editions"
    fi
}

# The jq filter for the selected build: its path, its Packer --only list, and its variables files. The
# build_files of the operating system, the distribution or Windows type, the version, and the edition
# are merged in that order. A version with editions needs an edition, and one without needs none.
# All selects every enabled edition, and merges their --only lists and build_files.
# shellcheck disable=SC2016 # $os, $dist, $version, $edition, and $all are jq variables.
build_filter='[.os[] | select(.name == $os) | . as $o | (.distributions // .types // [])[] | select(.description == $dist) | . as $d
    | .versions[$version] // [] | .[] | select((.enabled | tostring) == "true") | . as $v
    | select(has("editions") == ($edition != ""))
    | (if $edition == "" then [{}] else [.editions[] | select((.edition == $edition or $edition == $all) and (.enabled | tostring) == "true")] end)
    | select(length > 0) as $e
    | {path: $v.path, only: ($e | map(.only // []) | add), files: ([$o, $d, $v] + $e | map(.build_files // {}) | add | [.[]])}]
    | first // {path: null, only: [], files: []}'

# Prints the build directory for the selection, relative to the project, then each variables file.
list_build_files() {
    jq -r --arg os "$os" --arg dist "$dist" --arg version "$version" --arg edition "$edition" --arg all "$all_editions" \
        "$build_filter"' | (.path // empty), .files[]' "$json_path"
}

# Prints the Packer --only filter for the selection, or nothing when the build has no editions.
only_filter() {
    jq -r --arg os "$os" --arg dist "$dist" --arg version "$version" --arg edition "$edition" --arg all "$all_editions" \
        "$build_filter"' | .only | join(",")' "$json_path"
}

# Selects one of the items into $selection. The preset value is used when it is given, and the
# menu is shown otherwise. Returns 1 when the user goes back.
#
# Arguments: the option name, the preset value, the menu heading, the prompt, the prefix for each
# item, and whether the menu offers back (b) or info (i).
# Prints the build_username from the configuration, or PKR_VAR_build_username when it is not set there.
build_username() {
    local value
    value=$(sed -nE 's/^[[:space:]]*build_username[[:space:]]*=[[:space:]]*"([^"]*)".*/\1/p' "$config_path/build.pkrvars.hcl" | tail -n 1)
    printf '%s' "${value:-${PKR_VAR_build_username:-}}"
}

validate_linux_username() {
    local username=$1
    if [[ ! "$username" =~ ^[a-z_]([a-z0-9_-]{0,31}|[a-z0-9_-]{0,30}'\$')$ ]]; then
        error "Build username '$username' is invalid for Linux. Check the build.pkrvars.hcl file."
        printf '\nUsername validation rules:\n\n' >&2
        printf '1. It starts with a lowercase letter or an underscore.\n' >&2
        printf '2. It continues with up to 31 lowercase letters, numbers, underscores, or hyphens,\n' >&2
        printf '   or up to 30 of them followed by a dollar sign ($).\n' >&2
        exit 1
    fi
}

validate_windows_username() {
    local username=$1 forbidden='"/\[]:;|=,+*?<>@' i
    local valid=true
    if ((${#username} > 20)) || [[ "$username" =~ ^[.\ ]+$ ]]; then
        valid=false
    fi
    for ((i = 0; i < ${#forbidden}; i++)); do
        if [[ "$username" == *"${forbidden:i:1}"* ]]; then
            valid=false
        fi
    done
    if [[ "$valid" != true ]]; then
        error "Build username '$username' is invalid for Windows. Check the build.pkrvars.hcl file."
        printf '\nUsername validation rules:\n\n' >&2
        printf '1. It has at most 20 characters.\n' >&2
        printf '2. It does not consist only of periods or spaces.\n' >&2
        printf '3. It does not contain any of: %s\n' "$forbidden" >&2
        exit 1
    fi
}

# Set by prepare_build.
build_path=""
build_label=""
packer_args=()

# Resolves the selection to a build directory and Packer arguments. Returns 1 when the build
# directory does not exist.
prepare_build() {
    local relative only file
    local -a var_files=() missing=()

    load_items list_build_files
    if ((${#items[@]} < 2)) || [[ "${items[0]}" != builds/* ]]; then
        fail "No build path or build files found for $dist $version${edition:+ $edition} in $json_path."
    fi
    relative=${items[0]#builds/}
    relative=${relative%/}
    var_files=("${items[@]:1}")

    build_path="$script_path/builds/$relative/"
    build_label="$dist $version${edition:+ $edition}"
    if [[ "$edition" == "$all_editions" ]]; then
        build_label="$dist $version (all editions)"
    fi
    var_files+=("${relative//\//-}.pkrvars.hcl")

    if [[ ! -d "$build_path" ]]; then
        error "The build directory does not exist: $build_path"
        return 1
    fi

    only=$(only_filter)

    for file in "${var_files[@]}"; do
        if [[ ! -f "$config_path/$file" ]]; then
            missing+=("$file")
        fi
    done
    if ((${#missing[@]} > 0)); then
        if [[ " ${missing[*]} " == *" users.pkrvars.hcl "* && -f "$config_path/ansible.pkrvars.hcl" ]]; then
            fail "The Ansible account was removed, and users.pkrvars.hcl replaces ansible.pkrvars.hcl. Copy builds/users.pkrvars.hcl.example to $config_path/users.pkrvars.hcl, add the account to guest_users if you need it, and remove $config_path/ansible.pkrvars.hcl."
        fi
        fail "Missing configuration files in $config_path: ${missing[*]}. Run ./config.sh to create them."
    fi

    packer_args=(build -force)
    if [[ "$auto_continue" == true ]]; then
        packer_args+=(-on-error=cleanup)
    else
        packer_args+=(-on-error=ask)
    fi
    if [[ "$debug" == true ]]; then
        packer_args+=(-debug)
    fi
    if [[ -n "$only" ]]; then
        packer_args+=("--only=$only")
    fi
    for file in "${var_files[@]}"; do
        packer_args+=("-var-file=$config_path/$file")
    done
    packer_args+=("$build_path")
}

# Steps through the menus and the confirmation until a build is chosen. Going back clears the
# selection for that menu and the ones after it.
choose_build() {
    local state=os has_editions=false action kind
    while true; do
        case "$state" in
        os)
            load_items list_os
            select_item --os "$os" "Select a guest operating system" "Select a guest operating system: " "" info
            os=$selection
            state=dist
            ;;
        dist)
            load_items list_dists
            kind="$os distribution"
            if [[ "$os" == Windows ]]; then
                kind="$os type"
            fi
            if select_item --dist "$dist" "Select a $kind" "Enter a number of the $kind: " "" back; then
                dist=$selection
                state=version
            else
                os="" dist="" version="" edition=""
                state=os
            fi
            ;;
        version)
            load_items list_versions
            if select_item --version "$version" "Select a version" "Select a version: " "$dist " back; then
                version=$selection
                state=edition
            else
                dist="" version="" edition=""
                state=dist
            fi
            ;;
        edition)
            load_items list_editions
            has_editions=false
            if ((${#items[@]} > 0)); then
                has_editions=true
                if select_item --edition "$edition" "Select an edition" "Select an edition: " "$dist " back; then
                    edition=$selection
                    state=confirm
                else
                    version="" edition=""
                    state=version
                fi
            else
                edition=""
                state=confirm
            fi
            ;;
        confirm)
            if ! prepare_build; then
                if [[ "$auto_continue" == true ]]; then
                    exit 2
                fi
                while true; do
                    printf '\nWould you like to go (%sb%s)ack or (%sq%s)uit?\n' "$color_yellow" "$color_reset" "$color_red" "$color_reset"
                    read -r action || exit 1
                    case "$action" in
                    [bB]*) break ;;
                    [qQ]*) exit 0 ;;
                    esac
                done
                version="" edition=""
                state=version
                continue
            fi

            printf '\nBuild a %s virtual machine image for VMware vSphere?\n' "$build_label"

            if [[ "$auto_continue" == true ]]; then
                printf '\nAuto-continue is enabled. Skipping user prompt...\n'
                return 0
            fi

            while true; do
                read -r -p $'\n'"Would you like to (${color_green}c${color_reset})ontinue, go (${color_yellow}b${color_reset})ack, or (${color_red}q${color_reset})uit? " action || exit 1
                log_message info "User selected: $action"
                case "$action" in
                [cC]*)
                    return 0
                    ;;
                [qQ]*)
                    exit 0
                    ;;
                [bB]*)
                    if [[ "$has_editions" == true ]]; then
                        edition=""
                        state=edition
                    else
                        version="" edition=""
                        state=version
                    fi
                    break
                    ;;
                esac
            done
            ;;
        esac
    done
}

# Runs packer init and packer build for the prepared build, and sets build_status.
run_build() {
    local validate_username username requirements
    build_status=0

    validate_username=validate_linux_username
    if [[ "$os" == Windows ]]; then
        validate_username=validate_windows_username
    fi
    username=$(build_username)
    if [[ -z "$username" ]]; then
        fail "build_username is not set in $config_path/build.pkrvars.hcl or PKR_VAR_build_username."
    fi
    "$validate_username" "$username"

    printf '\nInitializing HashiCorp Packer and the required plugins...\n'
    log_message info "Running: packer init $build_path"
    packer init "$build_path" || build_status=$?
    if ((build_status != 0)); then
        error "packer init failed with exit status $build_status."
        return 0
    fi

    # Installs the Ansible collections once, so the parallel builds of a run do not install them at once.
    requirements="$script_path/ansible/$(tr '[:upper:]' '[:lower:]' <<<"$os")-requirements.yml"
    if [[ -f "$requirements" ]]; then
        printf 'Installing the Ansible collections...\n'
        log_message info "Running: ansible-galaxy collection install -r $requirements"
        ANSIBLE_CONFIG="$script_path/ansible/ansible.cfg" ansible-galaxy collection install -r "$requirements" ||
            build_status=$?
        if ((build_status != 0)); then
            error "ansible-galaxy failed with exit status $build_status."
            return 0
        fi
    fi

    printf 'Starting the build of %s...\n\n' "$build_label"
    if [[ "$show_command" == true ]]; then
        printf '\n%sThe following command is run for this build:%s\n\n' "$color_green" "$color_reset"
        printf '%s' "$color_blue"
        printf '%q ' packer "${packer_args[@]}"
        printf '%s\n\n' "$color_reset"
    fi
    log_message info "Running: packer ${packer_args[*]}"
    packer "${packer_args[@]}" || build_status=$?
    if ((build_status != 0)); then
        error "The build of $build_label failed with exit status $build_status."
    else
        log_message info "The build of $build_label finished."
    fi
}

while true; do
    choose_build
    run_build

    # With --auto-continue, run a single build and exit with the Packer exit status, so CI
    # pipelines fail when the build fails.
    if [[ "$auto_continue" == true ]]; then
        exit "$build_status"
    fi

    while true; do
        printf 'Would you like to (%sc%s)ontinue, or (%sq%s)uit? ' "$color_green" "$color_reset" "$color_red" "$color_reset"
        read -r action || exit "$build_status"
        log_message info "User selected: $action"
        case "$action" in
        [cC]*)
            os="" dist="" version="" edition=""
            break
            ;;
        [qQ]*)
            exit "$build_status"
            ;;
        esac
    done
done
