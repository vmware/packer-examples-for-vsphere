<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Role: base

Updates the operating system and installs the additional packages.

## Tasks

- **Linux:** updates every package and installs the additional packages for the distribution
  (`base_additional_packages` in `vars/main.yml`) and those of the build (`additional_packages`), after
  the repositories, such as EPEL, are set up. Installs cloud-init when `enable_cloudinit` is true.
- **Red Hat Enterprise Linux:** registers with Red Hat Subscription Manager and enables the CodeReady
  Builder repository. The `clean` role unregisters it. Without an activation key, it doesn't register and
  uses the repositories that are already configured, and doesn't install EPEL.
- **Red Hat Enterprise Linux and derivatives:** imports the RPM keys of the distribution, and installs EPEL
  (except on Fedora) when `base_epel_enabled` is true.
- **SUSE Linux Enterprise Server:** activates the Public Cloud module.
- **Debian:** installs and enables `systemd-timesyncd`, and removes the older kernels.
- **VMware Photon OS:** updates the repository URL and keys, and adds the groups that systemd and udev use
  at boot to the initramfs.
- **Windows:** turns off sleep, sets the build proxy for WinHTTP, and installs the Windows updates in
  `base_windows_update_categories`.

## Variables

| Variable                          | Type | Default                                                                    | Description                                                                                                         |
| --------------------------------- | ---- | -------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- |
| `additional_packages`             | list | Set by the playbook                                                        | The packages to install on Linux. Packer sets it from `additional_packages`.                                        |
| `enable_cloudinit`                | bool | Set by the playbook                                                        | Install cloud-init on Linux. Packer sets it from `vm_guest_os_cloudinit`.                                           |
| `guest_proxy_url`                 | str  | Set by the playbook                                                        | The proxy for the build. Empty for none.                                                                            |
| `guest_no_proxy`                  | str  | Set by the playbook                                                        | The hosts and domains that bypass the proxy, separated by commas.                                                   |
| `rhsm_activation_key`             | str  |                                                                            | The Red Hat Subscription Manager activation key. Red Hat Enterprise Linux only. Empty to build without registering. |
| `rhsm_organization`               | str  |                                                                            | The Red Hat Subscription Manager organization ID. Red Hat Enterprise Linux only.                                    |
| `base_epel_enabled`               | bool | `true`                                                                     | Install the EPEL repository on Red Hat Enterprise Linux and its derivatives.                                        |
| `base_windows_update_categories`  | list | `SecurityUpdates`, `CriticalUpdates`, `UpdateRollups`, `DefinitionUpdates` | The Windows Update classifications to install.                                                                      |
| `base_windows_update_reject_list` | list | `[]`                                                                       | The updates never to install, as knowledge base numbers or title patterns.                                          |
