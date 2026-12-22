<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Role: users

Configures the build user and the additional users on Linux.

## Tasks

- Adds `build_key` to the authorized keys of the build user, and gives the build user `sudo` for the
  build. The Packer shutdown command removes the rule and locks its password at the end of the build.
- Adds each user in `guest_users` with its own group, a locked password, and its public keys. A user with
  `sudo: true` can run any command with `sudo`, without a password.
- Locks the `root` password.

## Variables

| Variable         | Type | Default | Description                                                                   |
| ---------------- | ---- | ------- | ----------------------------------------------------------------------------- |
| `build_username` | str  |         | Required. The build user.                                                     |
| `build_key`      | str  |         | The public key of the build user. Empty for none.                             |
| `guest_users`    | list | `[]`    | The additional users, each with a `name`, one or more `ssh_keys`, and `sudo`. |

A `name` in `guest_users` can't be `root` or the build user, and each name must be different. `sudo`
defaults to `false`.
