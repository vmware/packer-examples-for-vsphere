#!/usr/bin/env bash
# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Runs the Bats tests the way the Tests workflow does.
#
# Usage:
#
#   .github/scripts/run-tests.sh
#
# Fails if a test is skipped. The suites skip tests when a tool is missing, so a skip means lost coverage.

set -euo pipefail

cd -P -- "$(dirname -- "$0")/../.."

results=$(mktemp)
trap 'rm -f -- "$results"' EXIT
bats --formatter tap tests/*/test | tee "$results"
if grep -E '^ok .* # skip' "$results"; then
    if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
        echo "::error::Tests were skipped. Add the missing tools to .devcontainer/Dockerfile."
    else
        echo "Error: Tests were skipped. Install the missing tools." >&2
    fi
    exit 1
fi
