#!/usr/bin/env bash
# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Validates and tests the Terraform modules the way the Validate workflow does.
#
# Usage:
#
#   .github/scripts/terraform-check.sh
#
# - Validates every module.
# - Runs terraform test with mocked providers: in a module for its tests/ folder, or in terraform/tests
#   for the examples.
# - In GitHub Actions, each module is a log group and each failure an error annotation.

set -euo pipefail

cd -P -- "$(dirname -- "$0")/../.."

group() {
    if [[ "${GITHUB_ACTIONS:-}" == true ]]; then echo "::group::$1"; else echo "==> $1"; fi
}
endgroup() {
    if [[ "${GITHUB_ACTIONS:-}" == true ]]; then echo "::endgroup::"; fi
}
error() {
    if [[ "${GITHUB_ACTIONS:-}" == true ]]; then echo "::error::$1"; else echo "Error: $1" >&2; fi
}

# Share the providers between the modules.
export TF_PLUGIN_CACHE_DIR="${TF_PLUGIN_CACHE_DIR:-$HOME/.terraform.d/plugin-cache}"
mkdir -p "$TF_PLUGIN_CACHE_DIR"

mapfile -t modules < <(find terraform -name '*.tf' -exec dirname {} \; | sort -u)
if ((${#modules[@]} == 0)); then
    error "No modules found."
    exit 1
fi
failed=()
for module in "${modules[@]}"; do
    group "$module"
    if ! terraform -chdir="$module" init -backend=false -input=false || ! terraform -chdir="$module" validate; then
        error "${module} is not valid."
        failed+=("$module")
    fi
    endgroup
done
echo "Validated ${#modules[@]} modules; ${#failed[@]} failed."

mapfile -t suites < <(find terraform -name '*.tftest.hcl' -exec dirname {} \; | sort -u)
if ((${#suites[@]} == 0)); then
    error "No tests found."
    exit 1
fi
tested=0
for suite in "${suites[@]}"; do
    dir="$suite"
    compgen -G "$dir/*.tf" >/dev/null || dir="$(dirname "$suite")"
    tested=$((tested + 1))
    group "$dir"
    if ! terraform -chdir="$dir" init -backend=false -input=false || ! terraform -chdir="$dir" test; then
        error "${dir} failed its tests."
        failed+=("$dir")
    fi
    endgroup
done
echo "Tested ${tested} suites."

if ((${#failed[@]})); then
    printf 'Failed: %s\n' "${failed[@]}"
    exit 1
fi
