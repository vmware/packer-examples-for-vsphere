# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

SHELL := bash
.SHELLFLAGS := -euo pipefail -c

.DEFAULT_GOAL := help

.PHONY: help
help: ## Display this help.
	@awk 'BEGIN { FS = ":.*## " } /^[a-z-]+:.*## / { printf "  %-20s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

# Checks. They run the same checks as the Lint, Validate, and Tests workflows, through the hooks in
# .pre-commit-config.yaml. The devcontainer includes the tools.

.PHONY: fmt lint validate test test-powershell ci
fmt: ## Format the Packer and Terraform files, including the .example files.
	packer fmt -recursive builds
	@# packer fmt skips the .example files, so format them through stdin.
	@git ls-files -z '*.pkrvars.hcl.example' | while IFS= read -r -d '' file; do \
		formatted=$$(mktemp); \
		packer fmt - <"$$file" >"$$formatted"; \
		cmp -s "$$formatted" "$$file" || { cat "$$formatted" >"$$file"; echo "$$file"; }; \
		rm -f "$$formatted"; \
	done
	terraform fmt -recursive terraform

lint: ## Run the linters (pre-commit hooks except the validate hooks).
	SKIP=packer-validate,terraform-validate,gitlab-ci pre-commit run --all-files

validate: ## Validate the Packer builds and Terraform modules, and check .gitlab-ci.yml.
	pre-commit run packer-validate --all-files
	pre-commit run terraform-validate --all-files
	pre-commit run gitlab-ci --all-files

test: ## Run the Bats tests.
	bats tests/*/test

test-powershell: ## Run the Pester tests.
	pre-commit run pester --all-files --hook-stage manual

ci: lint validate test ## Run the lint, validate, and test targets.

.PHONY: pre-commit-install pre-commit pre-commit-manual
pre-commit-install: ## Install the Git hook that runs the checks on each commit.
	pre-commit install

pre-commit: ## Run every pre-commit hook on every file.
	pre-commit run --all-files

pre-commit-manual: ## Also run the manual hooks (the Bats and Pester tests).
	pre-commit run --all-files --hook-stage manual

# Documentation

.PHONY: docs-install docs-serve docs-serve-live docs-build docs-uninstall
docs-install: ## Install the documentation tools.
	pip install --requirement .github/workflows/requirements.txt

docs-serve: ## Serve the documentation locally. It reloads when a page changes.
	zensical serve

# Kept for anyone who used it. zensical serve already reloads.
docs-serve-live: docs-serve

docs-build: ## Build the documentation.
	zensical build

docs-uninstall: ## Uninstall the documentation tools.
	pip uninstall -r .github/workflows/requirements.txt -y

# Generated files

.PHONY: update-gitlab-ci
update-gitlab-ci: ## Generate .gitlab-ci.yml from project.json and build-ci.tmpl.
	gomplate -d project=project.json -f build-ci.tmpl -o .gitlab-ci.yml
