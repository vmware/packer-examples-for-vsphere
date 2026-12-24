<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Role: clean

Removes the build state and the build credentials, so that virtual machines deployed from the template
don't share them.

## Tasks

- **Linux:** removes the package cache, logs, audit logs, `/tmp`, the SSH host keys, the machine ID,
  the static hostname, the DHCP leases, the shell history, and the persistent journal. The Packer
  shutdown command then removes the `sudo` rule of the build user and locks its password.
- **Linux:** turns off SSH password authentication when `ssh_password_authentication` is false.
- **Red Hat Enterprise Linux and SUSE Linux Enterprise Server:** unregisters from Red Hat Subscription
  Manager or SUSE Customer Center.
- **Windows:** resets the build proxy, and removes the answer files, the automatic logon values, the
  downloaded updates, the temporary files, and the event logs, and cleans the component store. When
  `windows_sysprep` is true, adds the script that generalizes Windows with Sysprep at the end of the build.
- **Linux and Windows:** trims the free space when `clean_trim` is true (`fstrim` on Linux,
  `Optimize-Volume -ReTrim` on Windows), so that the blocks freed by the build are returned to the
  datastore and the templates and OVF exports are smaller.
- **Linux and Windows:** resets the static IP address of the build to DHCP when `reset_static_ip` is set.
  This runs last.

## Variables

| Variable                      | Type | Default             | Description                                                                                      |
| ----------------------------- | ---- | ------------------- | ------------------------------------------------------------------------------------------------ |
| `build_username`              | str  |                     | Required. The build user.                                                                        |
| `enable_cloudinit`            | bool | Set by the playbook | Whether cloud-init configures the virtual machines deployed from the Linux template.             |
| `ssh_password_authentication` | bool | `true`              | Keep SSH password authentication on in the Linux template.                                       |
| `reset_static_ip`             | str  | Empty               | The static IP address of the build, reset to DHCP. Empty to keep it.                             |
| `guest_proxy_url`             | str  | Set by the playbook | The proxy for the build, removed from Windows. Empty for none.                                   |
| `windows_sysprep`             | bool | `false`             | Add the script that generalizes Windows with Sysprep, which Packer runs at the end of the build. |
| `clean_trim`                  | bool | `true`              | Trim the free space at the end of the build.                                                     |
