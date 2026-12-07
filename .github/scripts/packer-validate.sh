#!/usr/bin/env bash
# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Validates the Packer builds the way the Validate workflow does.
#
# Usage:
#
#   .github/scripts/packer-validate.sh [file...]
#
# - Validates the builds that contain the files.
# - Validates every build when no file is given, or when a file is outside a build, e.g. a shared
#   variables file or config.sh.
# - The variables come from the configuration that config.sh creates from the example files.

set -euo pipefail

cd -P -- "$(dirname -- "$0")/../.."

all=$(find builds -name '*.pkr.hcl' ! -name 'variables*.pkr.hcl' -exec dirname {} \; | sort -u)

builds=
if (($# == 0)); then
    builds=$all
fi
for file in "$@"; do
    dir=$(dirname -- "$file")
    while [[ "$dir" != . ]] && ! grep -qxF -- "$dir" <<<"$all"; do
        dir=$(dirname -- "$dir")
    done
    if [[ "$dir" == . ]]; then
        builds=$all
        break
    fi
    builds+="$dir"$'\n'
done
builds=$(sed '/^$/d' <<<"$builds" | sort -u)

if [[ -z "$builds" ]]; then
    echo "Error: No builds found." >&2
    exit 1
fi

config=$(mktemp -d)
trap 'rm -rf -- "$config"' EXIT
./config.sh "$config" >/dev/null

# Shared variables files are those not named after a build, e.g. vsphere.pkrvars.hcl.
shared=$(find builds -maxdepth 1 -name '*.pkrvars.hcl.example' -exec basename {} .example \; | sort)

count=0
failed=()
while IFS= read -r build; do
    count=$((count + 1))
    echo "==> ${build}"
    own="$config/$(tr / - <<<"${build#builds/}").pkrvars.hcl"
    declared=$(sed -n 's/^variable "\([^"]*\)".*/\1/p' "$build"/*.pkr.hcl | sort -u)
    args=()
    # Pass a shared file only when the build declares one of its variables.
    for file in $shared; do
        if grep -qxF "$declared" < <(sed -n 's/^\([a-z0-9_]*\) *=.*/\1/p' "$config/$file"); then
            args+=(-var-file="$config/$file")
        fi
    done
    if [[ ! -f "$own" ]]; then
        echo "Error: No variables file for ${build}: ${own#"$config"/}" >&2
        failed+=("$build")
    elif ! packer init "$build" >/dev/null ||
        ! packer validate ${args[@]+"${args[@]}"} -var-file="$own" "$build" </dev/null; then
        echo "Error: ${build} is not valid." >&2
        failed+=("$build")
    fi
done <<<"$builds"

echo "Validated ${count} builds; ${#failed[@]} failed."
if ((${#failed[@]})); then
    printf 'Failed: %s\n' "${failed[@]}"
    exit 1
fi
