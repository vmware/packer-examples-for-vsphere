#!/usr/bin/env bash
# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Checks the formatting of the Packer files the way the Validate workflow does.
#
# Usage:
#
#   .github/scripts/packer-fmt-check.sh

set -euo pipefail

cd -P -- "$(dirname -- "$0")/../.."

failed=0
packer fmt -check -diff -recursive builds || failed=1

# packer fmt skips the .example files, so check them through stdin. List them first, so a git error
# stops the script.
formatted=$(mktemp)
examples=$(mktemp)
trap 'rm -f -- "$formatted" "$examples"' EXIT
git ls-files -z '*.pkrvars.hcl.example' >"$examples"
if [[ ! -s "$examples" ]]; then
    echo "Error: No .example files found." >&2
    exit 1
fi
while IFS= read -r -d '' file; do
    packer fmt - <"$file" >"$formatted"
    if ! diff -u --label "$file" --label "$file (formatted)" "$file" "$formatted"; then
        failed=1
    fi
done <"$examples"

if ((failed)); then
    if [[ "${GITHUB_ACTIONS:-}" == true ]]; then echo "::error::Run make fmt."; else echo "Error: Run make fmt." >&2; fi
    exit 1
fi
