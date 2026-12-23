<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Role: configure

Configures the operating system.

## Tasks

- **Linux:** sets the same SSH daemon settings on every distribution and checks them with `sshd -T`:
  `root` can't sign in, keyboard-interactive authentication and X11 forwarding are off. Sets the hostname
  to `localhost`. Disables the services for hardware that a virtual machine doesn't have, such as
  Bluetooth, modems, RAID monitoring, and disk health (`configure_disabled_units`).
- **Linux, cloud-init:** configures cloud-init for vSphere, makes it wait for the volumes of
  `/var/lib/cloud` and `/var/log`, and stops it from adding the default user of the distribution. When
  `enable_cloudinit` is false, turns it off. Removes its state, so each virtual machine runs it as a new
  instance.
- **Red Hat Enterprise Linux and derivatives:** sets the SELinux state.
- **Debian:** keeps the contents of `/tmp` at boot, keeps the `kdump-tools` udev rule from writing under `/var` before it is mounted, and regenerates the SSH host keys on the first boot.
- **Windows:** sets the Explorer options, turns off hibernation, TLS 1.0, and TLS 1.1, turns on Remote
  Desktop, and secures Windows Remote Management when a virtual machine first starts.

## Variables

| Variable                         | Type | Default                 | Description                                                                                               |
| -------------------------------- | ---- | ----------------------- | --------------------------------------------------------------------------------------------------------- |
| `build_username`                 | str  |                         | Required. The build user.                                                                                 |
| `enable_cloudinit`               | bool | Set by the playbook     | Leave cloud-init on in the Linux template. Packer sets it from `vm_guest_os_cloudinit`.                   |
| `configure_disabled_units`       | list | See `defaults/main.yml` | The systemd units to disable on Linux. Units that aren't installed are skipped. Set to `[]` to keep them. |
| `configure_selinux_state`        | str  | `enforcing`             | The SELinux state: `enforcing`, `permissive`, or `disabled`.                                              |
| `configure_windows_rdp_nla`      | bool | `true`                  | Require Network Level Authentication for Remote Desktop.                                                  |
| `configure_windows_winrm_secure` | bool | `true`                  | Turn off Basic authentication and unencrypted traffic for Windows Remote Management at the first start.   |
