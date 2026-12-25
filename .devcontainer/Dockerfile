# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Use the base Ubuntu devcontainer image.
FROM mcr.microsoft.com/devcontainers/base:3.0.14-ubuntu26.04

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Tool versions. Update these to upgrade a tool; each download is verified before it is installed.
# The Tests and Validate workflows run in this image, so these are also the versions in CI.
# Each version is declared just before the layer that uses it, so a change rebuilds only that layer and later ones.
ARG PWSH_VERSION=7.7.1
# pre-commit installs actionlint, yamllint, ansible-lint, and textlint at the versions in
# .pre-commit-config.yaml. ShellCheck comes from Ubuntu and Hadolint from its release below.
ARG PRE_COMMIT_VERSION=4.7.0

# Set by BuildKit to the architecture of the image (amd64 or arm64).
ARG TARGETARCH

# Install the packages, PowerShell, Python3, Ansible, pre-commit, and the tools that the tests use, in
# one layer, so the apt cleanup shrinks it. Node.js runs the textlint hook. The PowerShell release
# publishes hashes.sha256 as UTF-16.
WORKDIR /tmp/install
RUN arch="${TARGETARCH:-$(dpkg --print-architecture)}" && \
    apt-get update && \
    apt-get install -y apt-transport-https ca-certificates curl git gnupg jq software-properties-common unzip wget whois xorriso && \
    add-apt-repository --yes --no-update ppa:ansible/ansible && \
    base="https://github.com/PowerShell/PowerShell/releases/download/v${PWSH_VERSION}" && \
    file="powershell_${PWSH_VERSION}-1.deb_${arch}.deb" && \
    echo "Downloading PowerShell ${PWSH_VERSION} (${arch})..." && \
    curl -fsSLO "${base}/${file}" && \
    curl -fsSLO "${base}/hashes.sha256" && \
    iconv -f UTF-16 -t UTF-8 hashes.sha256 | tr -d '\r' | awk -v file="${file}" '$2 == "*" file || $2 == file { print $1 "  " file }' | \
        sha256sum --check --strict && \
    apt-get update && \
    apt-get install -y python3 python3-pip pipx ansible bats shellcheck zsh nodejs npm "./${file}" && \
    export PIPX_HOME=/opt/pipx PIPX_BIN_DIR=/usr/local/bin && \
    pipx install "pre-commit==${PRE_COMMIT_VERSION}" && \
    apt-get autoremove -y && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /tmp/install/* && \
    pwsh --version && \
    ansible --version && \
    bats --version && \
    shellcheck --version && \
    pre-commit --version

# The PowerShell modules for the psscriptanalyzer pre-commit hook and the Pester tests. Pester matches the
# version in the Tests workflow. PowerShell also registers the Microsoft Artifact Registry ahead of the
# PowerShell Gallery, and it does not publish these modules, so install them from the gallery.
ARG PSSCRIPTANALYZER_VERSION=1.25.0
ARG PESTER_VERSION=6.3.0
RUN pwsh -NoLogo -NoProfile -NonInteractive -Command \
        "\$ErrorActionPreference = 'Stop'; \
        Install-PSResource -Name PSScriptAnalyzer -Version ${PSSCRIPTANALYZER_VERSION} -Repository PSGallery -Scope AllUsers -TrustRepository; \
        Install-PSResource -Name Pester -Version ${PESTER_VERSION} -Repository PSGallery -Scope AllUsers -TrustRepository; \
        Get-Module -ListAvailable PSScriptAnalyzer, Pester | Format-Table -AutoSize Name, Version"

ARG PACKER_VERSION=1.16.3
ARG TERRAFORM_VERSION=1.17.3
ARG GOMPLATE_VERSION=5.3.1
ARG TFLINT_VERSION=0.66.0
ARG HADOLINT_VERSION=2.16.1

# The fingerprint of the HashiCorp release signing key (https://www.hashicorp.com/security).
ARG HASHICORP_KEY_FINGERPRINT=C874011F0AB405110D02105534365D9472D7468F

# Install Packer, Terraform, Gomplate, TFLint, and Hadolint. The Packer and Terraform SHA256SUMS files
# must be signed by the HashiCorp release key. The others must match their release checksum files.
RUN arch="${TARGETARCH:-$(dpkg --print-architecture)}" && \
    export GNUPGHOME=/tmp/install/gnupg && \
    mkdir -m 700 "${GNUPGHOME}" && \
    curl -fsSL -o hashicorp.asc https://www.hashicorp.com/.well-known/pgp-key.txt && \
    gpg --batch --import hashicorp.asc && \
    gpg --batch --list-keys --with-colons | grep -qx "fpr:::::::::${HASHICORP_KEY_FINGERPRINT}:" && \
    for tool in "packer:${PACKER_VERSION}" "terraform:${TERRAFORM_VERSION}"; do \
        name="${tool%%:*}" && version="${tool#*:}" && \
        base="https://releases.hashicorp.com/${name}/${version}" && \
        zip="${name}_${version}_linux_${arch}.zip" && \
        echo "Installing ${name} ${version} (${arch})..." && \
        curl -fsSLO "${base}/${zip}" && \
        curl -fsSLO "${base}/${name}_${version}_SHA256SUMS" && \
        curl -fsSLO "${base}/${name}_${version}_SHA256SUMS.sig" && \
        gpg --batch --verify "${name}_${version}_SHA256SUMS.sig" "${name}_${version}_SHA256SUMS" && \
        grep " ${zip}\$" "${name}_${version}_SHA256SUMS" | sha256sum --check --strict && \
        unzip -o "${zip}" "${name}" -d /usr/local/bin || exit 1; \
    done && \
    base="https://github.com/hairyhenderson/gomplate/releases/download/v${GOMPLATE_VERSION}" && \
    file="gomplate_linux-${arch}" && \
    echo "Installing gomplate ${GOMPLATE_VERSION} (${arch})..." && \
    curl -fsSLO "${base}/${file}" && \
    curl -fsSLO "${base}/checksums-v${GOMPLATE_VERSION}_sha256.txt" && \
    awk -v file="${file}" '$2 == "bin/" file { print $1 "  " file }' "checksums-v${GOMPLATE_VERSION}_sha256.txt" | \
        sha256sum --check --strict && \
    install -m 0755 "${file}" /usr/local/bin/gomplate && \
    base="https://github.com/terraform-linters/tflint/releases/download/v${TFLINT_VERSION}" && \
    zip="tflint_linux_${arch}.zip" && \
    echo "Installing tflint ${TFLINT_VERSION} (${arch})..." && \
    curl -fsSLO "${base}/${zip}" && \
    curl -fsSLO "${base}/checksums.txt" && \
    grep " ${zip}\$" checksums.txt | sha256sum --check --strict && \
    unzip -o "${zip}" tflint -d /usr/local/bin && \
    hadolint_arch=$([ "${arch}" = amd64 ] && echo x86_64 || echo "${arch}") && \
    base="https://github.com/hadolint/hadolint/releases/download/v${HADOLINT_VERSION}" && \
    file="hadolint-linux-${hadolint_arch}" && \
    echo "Installing hadolint ${HADOLINT_VERSION} (${arch})..." && \
    curl -fsSLO "${base}/${file}" && \
    curl -fsSLO "${base}/checksums.sha256" && \
    grep -E " \\*?${file}\$" checksums.sha256 | sha256sum --check --strict && \
    install -m 0755 "${file}" /usr/local/bin/hadolint && \
    rm -rf /tmp/install/* && \
    packer version && \
    terraform version && \
    gomplate --version && \
    tflint --version && \
    hadolint --version

WORKDIR /

# Add ~/.local/bin of the devcontainer user (pip install --user, pipx) to the PATH. $HOME is not set at
# build time, so name the directory.
ENV PATH="/home/vscode/.local/bin:${PATH}"
