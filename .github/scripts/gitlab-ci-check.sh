#!/usr/bin/env bash
# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Checks that .gitlab-ci.yml matches project.json and build-ci.tmpl, the way the Validate workflow does.
#
# Usage:
#
#   .github/scripts/gitlab-ci-check.sh

set -euo pipefail

cd -P -- "$(dirname -- "$0")/../.."

generated=$(mktemp)
trap 'rm -f -- "$generated"' EXIT
gomplate -d project=project.json -f build-ci.tmpl -o "$generated"
if ! diff -u --label .gitlab-ci.yml --label generated .gitlab-ci.yml "$generated"; then
    if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
        echo "::error::.gitlab-ci.yml is out of date. Run make update-gitlab-ci."
    else
        echo "Error: .gitlab-ci.yml is out of date. Run make update-gitlab-ci." >&2
    fi
    exit 1
fi
