<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Module: cloud-init

Renders the cloud-init metadata and user data for the VMware datasource. Pass its `extra_config` output
to the `virtual-machine` module. The Linux templates need cloud-init, which a build keeps when
`vm_guest_os_cloudinit` is true.

## Usage

```hcl
module "cloud_init" {
  source = "../../modules/cloud-init"

  hostname    = "app01"
  ethernets   = [{ name = "ens33", ipv4_address = "172.16.100.192/24", ipv4_gateway = "172.16.100.1" }]
  dns_servers = ["172.16.11.4", "172.16.11.5"]
  dns_search  = ["example.com"]
  users = [{
    name                = "terraform"
    ssh_authorized_keys = [file("~/.ssh/id_ed25519.pub")]
  }]
}
```

An entry in `ethernets` has `name`, `ipv4_address`, `ipv4_gateway`, and the IPv6 equivalents; an entry in `users` has `name`, `password_encrypted`, `ssh_authorized_keys`, `groups`, and more.

## Inputs

| Name           | Type           | Default                | Description                                                                                                                                                                                                                                                                                                                          |
| -------------- | -------------- | ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `hostname`     | `string`       | Required               | The hostname of the guest.                                                                                                                                                                                                                                                                                                           |
| `instance_id`  | `string`       | `null`                 | The cloud-init instance ID. cloud-init runs its per-instance modules again when it changes. Leave it null to use the hostname.                                                                                                                                                                                                       |
| `ethernets`    | `list(object)` | `[{ name = "ens33" }]` | The network interfaces, by their name in the guest: ens33 for most templates, and eth0 for Photon OS and SUSE Linux Enterprise Server 15. An interface without an ipv4_address uses DHCP. Addresses use prefix notation, such as 172.16.100.192/24. dns_servers and dns_search default to the module inputs of the same name.        |
| `dns_servers`  | `list(string)` | `[]`                   | The IP addresses of the DNS servers. With DHCP, leave it empty to use the DNS servers from the DHCP server.                                                                                                                                                                                                                          |
| `dns_search`   | `list(string)` | `[]`                   | The DNS search domains, used with dns_servers.                                                                                                                                                                                                                                                                                       |
| `users`        | `list(object)` | `[]`                   | The users that cloud-init creates. password_encrypted is an encrypted password, such as the output of 'mkpasswd -m sha-512'; leave it null to lock the password and sign in with an SSH key. sudo gives passwordless sudo. The distribution's default user is not created.                                                           |
| `cloud_config` | `any`          | `{}`                   | More cloud-config modules for the user data, such as packages, runcmd, or write_files. users comes from the users input.                                                                                                                                                                                                             |

## Outputs

| Name           | Description                                                                                                 |
| -------------- | ----------------------------------------------------------------------------------------------------------- |
| `metadata`     | The instance metadata and network configuration, as YAML.                                                   |
| `userdata`     | The cloud-config user data.                                                                                 |
| `extra_config` | The guestinfo settings for the VMware datasource, for the extra_config input of the virtual-machine module. |

The attributes of the object inputs and their checks are in [`variables.tf`](https://github.com/vmware/packer-examples-for-vsphere/blob/develop/terraform/modules/cloud-init/variables.tf).
