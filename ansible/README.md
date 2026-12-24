<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Ansible Roles

The builds run Ansible over SSH (Linux) or WinRM (Windows) after the operating system is installed. The
Packer Plugin for Ansible runs a playbook, and the playbook runs the roles in order:

| Playbook               | Roles                                     |
| ---------------------- | ----------------------------------------- |
| `linux-playbook.yml`   | `base`, `users`, `configure`, and `clean` |
| `windows-playbook.yml` | `base`, `configure`, and `clean`          |

| Role        | Purpose                                                                                        |
| ----------- | ---------------------------------------------------------------------------------------------- |
| `base`      | Updates the operating system and installs the additional packages and cloud-init.              |
| `users`     | Adds the key of the build user, and the additional users (`guest_users`). Linux only.          |
| `configure` | Configures the SSH daemon, cloud-init, SELinux, Remote Desktop, and Windows Remote Management. |
| `clean`     | Removes the build state and the build credentials, so the template can be cloned.              |

## Variables

Each build passes its variables to the playbook with `--extra-vars` in the `ansible` provisioner of its
`.pkr.hcl` file. Secrets, such as the build password and the Red Hat Subscription Manager values, are
passed in the environment and read with a lookup, so they don't show in the process list of the build
host.

Each role checks its variables when it starts (`meta/argument_specs.yml`) and stops with a message that
names a variable that is missing or has the wrong type. To list the variables of a role, run:

```shell
ansible-doc --type role --roles-path ansible/roles base
```

To change a role default, such as `configure_selinux_state`, set it in `ansible_extra_vars`.

## Your Own Roles

The playbooks run the roles in `ansible_extra_roles` after the `configure` role and before the `clean`
role, with the variables in `ansible_extra_vars`. `ansible_extra_roles_path` adds a path to the roles
path. See the configuration docs for an example.

## Collections

The playbooks use the collections in `linux-requirements.yml` and `windows-requirements.yml`, which the
`ansible` provisioner installs before it runs the playbook.
