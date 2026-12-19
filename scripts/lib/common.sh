#!/usr/bin/env bash
# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Functions shared by build.sh, download.sh, and config.sh. Source this file; don't run it.
#
# set-envvars.sh doesn't use it: it is sourced into the user's Bash or Zsh shell, where these
# functions would stay defined and fail would exit the shell.
#
# The scripts that source this file set these variables:
#
# - json_path:                      The project file, for the menus and the project information.
# - logging_enabled, log_file:      Whether log_message writes, and where.
# - auto_continue:                  Whether select_item may prompt.
# - project_name, project_version:  The title of the menus and the project information.
# - menu_subtitle:                  The subtitle of the menus, such as "B U I L D".
# - branch_name:                    Optional. Added to the title when it is set.
#
# They also define show_help, which usage_error and show_info print.
#
# ShellCheck can't see those variables, or the scripts' use of the ones this file sets.
# shellcheck disable=SC2034,SC2154

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    printf 'Error: Source %s instead of running it.\n' "$0" >&2
    exit 1
fi

# The colours, which are empty when the output isn't a terminal or when NO_COLOR is set.
color_red=""
color_green=""
color_yellow=""
color_blue=""
color_bold=""
color_reset=""
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
    color_red=$'\033[0;31m'
    color_green=$'\033[0;32m'
    color_yellow=$'\033[0;33m'
    color_blue=$'\033[0;34m'
    color_bold=$'\033[1m'
    color_reset=$'\033[0m'
fi

# Prints a path as an absolute path, relative to the working directory, without a trailing slash.
absolute_path() {
    local path=$1
    [[ "$path" == /* ]] || path="$PWD/$path"
    [[ "$path" == / ]] || path=${path%/}
    printf '%s' "$path"
}

# Prints the arguments in lower case.
lower() {
    printf '%s' "$*" | tr '[:upper:]' '[:lower:]'
}

# Removes the terminal escape sequences from the input.
strip_color() {
    sed -E $'s/\x1b\\[[0-9;]*[A-Za-z]//g'
}

# Writes a message to the log file when logging is enabled. The type is error, warn, or info.
log_message() {
    [[ "${logging_enabled:-false}" == true ]] || return 0
    printf '%s [%s]: %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$(printf '%s' "$1" | tr '[:lower:]' '[:upper:]')" \
        "$(printf '%s' "$2" | strip_color)" >>"$log_file"
}

# Prints a message on a line and writes it to the log. The type is error, warn, or info.
print_message() {
    printf '%s\n' "$2"
    log_message "$1" "$2"
}

# Prints an error message.
error() {
    printf '%s✘ Error:%s %s\n' "$color_red" "$color_reset" "$1" >&2
    log_message error "$1"
}

# Prints an error message and exits, with status 1 unless another is given.
fail() {
    error "$1"
    exit "${2:-1}"
}

# Prints a warning: a highlighted label, then the message.
warn() {
    printf '%s%s%s %s\n' "$color_yellow" "$1" "$color_reset" "$2"
    log_message warn "$1 $2"
}

# Prints an error and the help, and exits with status 2.
usage_error() {
    error "$1"
    printf '\n' >&2
    show_help >&2
    exit 2
}

# Fails unless the option has a value.
require_value() {
    if [[ $# -lt 2 || -z "$2" ]]; then
        usage_error "$1 requires a value."
    fi
}

clear_screen() {
    if [[ -t 1 ]]; then
        clear
    fi
}

# Waits for Enter.
press_enter() {
    printf 'Press %sEnter%s to continue.\n' "$color_green" "$color_reset"
    read -r || exit 1
}

# Prints the project name and version, and the branch when it is set, above the menu subtitle,
# centred on 80 columns.
print_title() {
    local title="$project_name $project_version" subtitle=$menu_subtitle line_width=80 padding
    if [[ -n "${branch_name:-}" ]]; then
        title="$title (Branch: $branch_name)"
    fi
    padding=$(((line_width - ${#title}) / 2))
    ((padding > 0)) || padding=0
    printf '%s%*s%s%s\n' "$color_blue" "$padding" '' "$title" "$color_reset"
    padding=$(((line_width - ${#subtitle}) / 2))
    printf '%s%*s%s%s\n' "$color_green" "$padding" '' "$subtitle" "$color_reset"
}

# Displays the information about the project.
show_info() {
    clear_screen
    printf '%s%s%s: %s%s%s\n\n' "$color_green" "$project_name" "$color_reset" "$color_blue" "$project_version" "$color_reset"
    printf 'Copyright 2023-%s Broadcom. All Rights Reserved.\n\n' "$(date +%Y)"
    printf 'License: %s\n\n' "$(jq -r '.project.license[0].name // ""' "$json_path")"
    printf '%s\n\n' "$(jq -r '.project.description // ""' "$json_path")"
    printf 'GitHub Repository: %s\n' "$(jq -r '.project.urls.github // ""' "$json_path")"
    printf 'Documentation: %s\n\n' "$(jq -r '.project.urls.documentation // ""' "$json_path")"
    show_help
    press_enter
}

# The jq filter for the selected distribution or Windows type.
# shellcheck disable=SC2016 # $os and $dist are jq variables.
dist_filter='.os[] | select(.name == $os) | (.distributions // .types // [])[] | select(.description == $dist)'

list_os() {
    jq -r '.os[].name' "$json_path"
}

list_dists() {
    jq -r --arg os "$os" '.os[] | select(.name == $os) | (.distributions // .types // [])[] | .description' "$json_path" | sort
}

# Loads the output lines of a command into the items array.
items=()
load_items() {
    local line
    items=()
    while IFS= read -r line; do
        if [[ -n "$line" ]]; then
            items+=("$line")
        fi
    done < <("$@")
}

# Prints the name of a selection option for messages.
option_noun() {
    case "$1" in
    --os) printf 'OS' ;;
    --dist) printf 'distribution' ;;
    --arch) printf 'architecture' ;;
    *) printf '%s' "${1#--}" ;;
    esac
}

# Selects one of the items into $selection. The preset value is used when it is given, and the
# menu is shown otherwise. Returns 1 when the user goes back.
#
# Arguments: the option name, the preset value, the menu heading, the prompt, the prefix for each
# item, and whether the menu offers back (b) or info (i).
selection=""
select_item() {
    local option=$1 preset=$2 heading=$3 prompt=$4 prefix=$5 extra=$6 noun input i
    local show_menu=true
    noun=$(option_noun "$option")

    if ((${#items[@]} == 0)); then
        fail "No $noun options found in $json_path."
    fi

    if [[ -n "$preset" ]]; then
        for i in "${items[@]}"; do
            if [[ "$i" == "$preset" ]]; then
                selection=$preset
                printf '%s✔ Selected %s:%s %s\n' "$color_green" "$noun" "$color_reset" "$selection"
                return 0
            fi
        done
        error "Unsupported $noun: $preset."
        printf '%sℹ Supported options are:%s\n' "$color_blue" "$color_reset" >&2
        for i in "${items[@]}"; do
            printf '%s- %s%s\n' "$color_blue" "$i" "$color_reset" >&2
        done
        exit 2
    fi

    if [[ "${auto_continue:-false}" == true ]]; then
        usage_error "--auto-continue requires $option."
    fi

    while true; do
        if [[ "$show_menu" == true ]]; then
            clear_screen
            print_title
            printf '\n%s:\n\n' "$heading"
            for i in "${!items[@]}"; do
                printf '%s: %s%s\n' "$((i + 1))" "$prefix" "${items[$i]}"
            done
            if [[ "$extra" == info ]]; then
                printf '\nEnter %sq%s to quit or %si%s for info.\n\n' "$color_red" "$color_reset" "$color_blue" "$color_reset"
            else
                printf '\nEnter %sb%s to go back, or %sq%s to quit.\n\n' "$color_green" "$color_reset" "$color_red" "$color_reset"
            fi
            show_menu=false
        fi

        if ! read -r -p "$prompt" input; then
            fail "No input. Exiting."
        fi
        case "$input" in
        [qQ])
            exit 0
            ;;
        [bB])
            if [[ "$extra" == back ]]; then
                return 1
            fi
            ;;
        [iI])
            if [[ "$extra" == info ]]; then
                show_info
                show_menu=true
                continue
            fi
            ;;
        *)
            if [[ "$input" =~ ^[0-9]+$ ]] && ((10#$input >= 1 && 10#$input <= ${#items[@]})); then
                selection=${items[10#$input - 1]}
                log_message info "Selected $noun: $selection"
                return 0
            fi
            ;;
        esac
        printf '\n'
        warn "Invalid Selection:" "Enter a number between 1 and ${#items[@]}."
        printf '\n'
    done
}
