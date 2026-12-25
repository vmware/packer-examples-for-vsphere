<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Custom Templates Tests

This directory contains tests for custom templates.

The tests are written in [Bats](https://bats-core.readthedocs.io/en/stable/).

## Overview

- Install `bats-core`
  - `brew install bats-core` on macOS
- Run `bats test` on each directory

The `build/`, `config/`, `download/`, `manifest/`, and `set-envvars/` directories test `build.sh`,
`config.sh`, `download.sh`, the build manifests, and `set-envvars.sh`. Run them from the project root, for example
`bats tests/download/test`. The `common/` directory tests `scripts/lib/common.sh`, the functions that
`build.sh`, `config.sh`, and `download.sh` share. The Zsh and Packer tests are skipped when those tools are missing.
The `Tests` workflow (`.github/workflows/tests.yml`) runs every suite in the devcontainer on pull requests
and fails if any test is skipped.

The `secrets/` directory checks that no build passes a sensitive variable on the Ansible command line,
where other users of the build host can see it. A build passes a secret in `ansible_env_vars`, and reads
it with an escaped `lookup('ansible.builtin.env', ...)` in `extra_arguments`, as the Windows and RHEL
builds do. It also checks that every sensitive variable that can hold any text rejects `{{`, because
the Packer plugins render their settings as Go templates.

The `builds/` directory checks that every build takes `convert_to_template` from
`common_template_conversion`, and `remote_cache_cleanup` from `common_remote_cache_cleanup`, instead of
setting them itself. It also checks that each build names its manifest with a UTC timestamp, such as
`20261208T174939Z.json`, which has no colons or spaces, and that no Linux installer template receives the
plaintext `build_password`: the templates use `build_password_encrypted`, and the files are served over
HTTP or uploaded to the datastore. It also checks that each build finds the repository from its own
directory (`local.repo_root`) instead of the working directory (`path.cwd`), and that each Linux build
keeps SSH password authentication on by default (`build_ssh_password_authentication`) and passes the
setting to Ansible.

The `project/` directory checks `project.json` with `jq`: that every `enabled` flag is a boolean, that
each build has the fields `build.sh` and `download.sh` read, that every build directory has exactly one entry
with its `path`, that each Windows edition's `only` list names sources its build defines, that architectures,
checksum algorithms, and version requirements have values the scripts accept, that every configuration file it
names has an example in `builds/`, and that each build's example `iso_file` is the file that `download.sh` saves.
`project.schema.json` describes the file for editors; the tests don't validate against it.

The `docs/` directory checks the references in the pages in `docs/`. Each included example file starts on
the first line after its comment header and runs to the end, and each highlighted line is a section
comment, so a change to an example's header can't cut or shift the snippet. Each `builds/`, `ansible/`,
`scripts/`, `terraform/`, and `tests/` path exists, each `config/*.pkrvars.hcl` file is one that
`config.sh` creates, and the examples use the newest version of each operating system in `project.json`.
A failure lists each page and line to update.

The `gitlab-ci/` directory checks `.gitlab-ci.yml`: that it is what `build-ci.tmpl` generates from
`project.json` (when `gomplate` is installed), and that its jobs run the same builds, with the same
configuration files and `--only` filters, as the `build.sh` commands in `tests/build/golden/commands.txt`.

The `clean-network/` directory runs the Ansible tasks that reset a static IP address to DHCP at the end of a
Linux build (`ansible/roles/clean/tasks/network.yml`) against fixture files for netplan, ifupdown,
systemd-networkd, and wicked, and against a fake `nmcli` for NetworkManager. It needs `ansible-playbook`.

The `network/` and `storage/` directories render the `data/network.pkrtpl.hcl` and
`data/storage.pkrtpl.hcl` template of every Linux build with Packer, and compare each one with the golden
file for its installer (Autoinstall, Kickstart, Preseed, or Photon). A new distribution must be added to
`installer()` in the `test` script. To update the golden files after an intended template change, run
`UPDATE_GOLDEN=1 bats tests/network/test tests/storage/test`, then review the diff. The network tests also
render the Kickstart template with a static IP and neither DNS servers nor a device name, and check that
every Kickstart build passes the static IP to the installer at boot (`ip=`) in the same way.

The `windows/` directory tests `scripts/windows/windows-init.ps1`, `scripts/windows/windows-vmtools.ps1`, and
`ansible/roles/clean/files/windows-reset-network.ps1`
with [Pester](https://pester.dev/) 6, mocking the commands that change the system. Run
`Invoke-Pester tests/windows` in PowerShell. The `Tests` workflow runs them in Windows PowerShell 5.1, which
runs the scripts during the Windows builds.

`tests/build/golden/commands.txt` records the Packer commands for every build in `project.json`.
After an intended change, regenerate it with `UPDATE_GOLDEN=1 bats tests/build/test` and review the diff.

## Folder Structure

- `golden/`: Golden files
- `test`: Test script
- `test.pkr.hcl`, `variables.pkr.hcl`: Packer configuration that renders a template
- `test-*.pkrvars.hcl`: Variables for each test case

## Reference

### Kickstart for Red Hat Enterprise Linux 8

- [Kickstart commands and options reference](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/8/html/system_design_guide/kickstart-commands-and-options-reference_system-design-guide#kickstart-commands-for-installation-program-configuration-and-flow-control_kickstart-commands-and-options-reference)
- [bootloader](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/8/html/system_design_guide/kickstart-commands-and-options-reference_system-design-guide#bootloader-required_kickstart-commands-for-handling-storage)
- [zerombr](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/8/html/system_design_guide/kickstart-commands-and-options-reference_system-design-guide#zerombr_kickstart-commands-for-handling-storage)
- [clearpart](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/8/html/system_design_guide/kickstart-commands-and-options-reference_system-design-guide#clearpart_kickstart-commands-for-handling-storage)
- [part](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/8/html/system_design_guide/kickstart-commands-and-options-reference_system-design-guide#part-or-partition_kickstart-commands-for-handling-storage)
- [volgroup](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/8/html/system_design_guide/kickstart-commands-and-options-reference_system-design-guide#volgroup_kickstart-commands-for-handling-storage)
- [logvol](https://access.redhat.com/documentation/en-us/red_hat_enterprise_linux/8/html/system_design_guide/kickstart-commands-and-options-reference_system-design-guide#logvol_kickstart-commands-for-handling-storage)

### Preseed for Debian

- [DebianInstaller - Preseed](https://wiki.debian.org/DebianInstaller/Preseed)
- [DebianInstaller - Preseed Network](https://www.debian.org/releases/stable/amd64/apbs04.en.html#preseed-network)
- [DebianInstaller - Preseed Partman](https://www.debian.org/releases/stable/amd64/apbs04.en.html#preseed-partman)
- [DebianInstaller - Partman Source Code](https://salsa.debian.org/installer-team?filter=Partman)
- [DebianInstaller - Partman Auto Documentation](https://salsa.debian.org/installer-team/debian-installer/-/blob/master/doc/devel/partman-auto-recipe.txt)

### Autoinstall for Ubuntu Server

- [Automated Server installer config file reference](https://ubuntu.com/server/docs/install/autoinstall-reference)
- [Netplan Network](https://netplan.readthedocs.io/en/latest/netplan-yaml/)
- [Curtin Storage](https://curtin.readthedocs.io/en/latest/topics/storage.html)
- [disk](https://curtin.readthedocs.io/en/latest/topics/storage.html#disk-command)
- [partition](https://curtin.readthedocs.io/en/latest/topics/storage.html#partition-command)
- [format](https://curtin.readthedocs.io/en/latest/topics/storage.html#format-command)
- [mount](https://curtin.readthedocs.io/en/latest/topics/storage.html#mount-command)
- [lvm_volgroup](https://curtin.readthedocs.io/en/latest/topics/storage.html#lvm-volgroup-command)
- [lvm_partition](https://curtin.readthedocs.io/en/latest/topics/storage.html#lvm-partition-command)

### VMware Photon OS

- [Kickstart Configuration](https://github.com/vmware/photon-os-installer/blob/master/photon_installer/ks_config.txt)
