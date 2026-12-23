<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Module: virtual-machine

Clones a virtual machine from a template or a content library item (OVF template or virtual machine
template), with guest customization for Linux or Windows, or with cloud-init. It takes IDs, so you can
pass the outputs of the `placement` and `image` modules, or IDs from your own data sources.

It supports:

- A clone of a template keeps the guest ID, firmware, Secure Boot, virtual TPM, SCSI controller, adapter
  type, and disks of the template, unless you set them.
- Several network adapters, each with a static MAC address if you need one.
- Disks: grow the disks of the image, add disks with their own datastore, storage policy, and disk mode,
  and use a datastore cluster for Storage DRS.
- Guest customization for Linux and Windows, with static IPv4 and IPv6 addresses or DHCP for each
  adapter, joining an Active Directory domain or a workgroup, and run-once commands.
- cloud-init, through the `extra_config` output of the `cloud-init` module.
- Linked clones, tags, custom attributes, notes, CPU and memory hot add, and the virtual hardware
  version.

Each input is checked when you plan, so a mistake such as a gateway outside the network of the address,
a Windows computer name longer than 15 characters, or a disk smaller than the disk of the image fails
before anything is created.

The module ignores changes to the image after the virtual machine is created. A new template, or a new
HCP Packer channel assignment, applies to new virtual machines only.

## Usage

```hcl
module "virtual_machine" {
  source = "../../modules/virtual-machine"

  name             = "app01"
  folder           = module.placement.folder
  resource_pool_id = module.placement.resource_pool_id
  datastore_id     = module.placement.datastore_id
  image            = module.image.image
  num_cpus         = 2
  memory           = 4096
  network_interfaces = [
    for network_id in module.placement.network_ids : { network_id = network_id }
  ]
  disks = [
    {},             # The system disk of the image, at its size.
    { size = 100 }, # A new data disk.
  ]
  extra_config = module.cloud_init.extra_config
}
```

For Windows, set `guest_customization.windows`, such as `computer_name`, `admin_password`, and `join_domain`, instead of `extra_config`. The Windows images aren't generalized, so deploy them with guest customization, which runs Sysprep on each clone.

## Inputs

| Name                           | Type           | Default  | Description                                                                                                                                                                                                                                                                                                               |
| ------------------------------ | -------------- | -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `name`                         | `string`       | Required | The name of the virtual machine in vSphere.                                                                                                                                                                                                                                                                               |
| `folder`                       | `string`       | `null`   | The path of the virtual machine folder, relative to the virtual machine folder of the datacenter, such as `workloads/linux`. Leave it null for the root folder.                                                                                                                                                           |
| `resource_pool_id`             | `string`       | Required | The managed object ID of the resource pool, such as the resource_pool_id output of the placement module.                                                                                                                                                                                                                  |
| `datastore_id`                 | `string`       | `null`   | The managed object ID of the datastore. Set this or datastore_cluster_id.                                                                                                                                                                                                                                                 |
| `datastore_cluster_id`         | `string`       | `null`   | The managed object ID of the datastore cluster, for placement by Storage DRS. Set this or datastore_id.                                                                                                                                                                                                                   |
| `storage_policy_id`            | `string`       | `null`   | The ID of the storage policy for the virtual machine home. Leave it null for the datastore default.                                                                                                                                                                                                                       |
| `image`                        | `object`       | Required | The image to clone, such as the image output of the image module. A template supplies its own hardware settings; a content library item supplies only its ID.                                                                                                                                                             |
| `linked_clone`                 | `bool`         | `false`  | Create a linked clone from the latest snapshot of the template. Only for a template image with one snapshot.                                                                                                                                                                                                              |
| `clone_timeout`                | `number`       | `30`     | The minutes to wait for the clone to complete.                                                                                                                                                                                                                                                                            |
| `num_cpus`                     | `number`       | Required | The number of virtual processors.                                                                                                                                                                                                                                                                                         |
| `num_cores_per_socket`         | `number`       | `null`   | The number of cores in each virtual socket. Leave it null for one core per socket.                                                                                                                                                                                                                                        |
| `memory`                       | `number`       | Required | The memory in MB, such as 4096.                                                                                                                                                                                                                                                                                           |
| `cpu_hot_add_enabled`          | `bool`         | `false`  | Allow virtual processors to be added while the virtual machine is on.                                                                                                                                                                                                                                                     |
| `memory_hot_add_enabled`       | `bool`         | `false`  | Allow memory to be added while the virtual machine is on.                                                                                                                                                                                                                                                                 |
| `firmware`                     | `string`       | `null`   | The firmware, efi. BIOS is not supported. Leave it null to keep the firmware of a template image.                                                                                                                                                                                                                                        |
| `efi_secure_boot_enabled`      | `bool`         | `null`   | Turn on UEFI Secure Boot. Needs efi firmware. Leave it null to keep the setting of a template image.                                                                                                                                                                                                                      |
| `vtpm_enabled`                 | `bool`         | `null`   | Add a virtual TPM, as Windows 11 needs. Needs efi firmware and a key provider in vCenter. Leave it null to keep the setting of a template image.                                                                                                                                                                          |
| `hardware_version`             | `number`       | `null`   | The virtual hardware version to upgrade to, such as 21. Leave it null to keep the version of the image.                                                                                                                                                                                                                   |
| `enable_disk_uuid`             | `bool`         | `null`   | Expose the disk UUIDs to the guest (disk.EnableUUID), which some storage drivers need.                                                                                                                                                                                                                                    |
| `network_interfaces`           | `list(object)` | Required | The network adapters, in order. adapter_type defaults to the adapter of a template image, or vmxnet3. Set mac_address for a static MAC address.                                                                                                                                                                           |
| `disks`                        | `list(object)` | `[]`     | The virtual disks, in order. The first entries match the disks of the image and can grow them, but not shrink them; a null size keeps the size of the image. Entries after the disks of the image add new disks, and need a size. A content library image has no disk facts, so each entry needs a size. Sizes are in GB. |
| `guest_customization`          | `object`       | `null`   | The vSphere guest customization: set `linux` or `windows`. network_interfaces match the network adapters in order; an adapter without an entry, or with a null ipv4_address, uses DHCP. Addresses use prefix notation, such as 172.16.100.10/24. Leave it null to skip guest customization, as with cloud-init.           |
| `extra_config`                 | `map(string)`  | `{}`     | Advanced settings (extraConfig), such as the extra_config output of the cloud-init module for the VMware datasource.                                                                                                                                                                                                      |
| `extra_config_reboot_required` | `bool`         | `false`  | Restart the virtual machine when extra_config changes. The guestinfo settings of cloud-init don't need a restart, and cloud-init reads them only when the instance ID changes.                                                                                                                                            |
| `annotation`                   | `string`       | `null`   | The notes of the virtual machine.                                                                                                                                                                                                                                                                                         |
| `tag_ids`                      | `list(string)` | `[]`     | The IDs of the vSphere tags to attach, such as the tag_ids output of the placement module.                                                                                                                                                                                                                                |
| `custom_attributes`            | `map(string)`  | `{}`     | The custom attribute values, keyed by custom attribute ID.                                                                                                                                                                                                                                                                |
| `wait_for_guest_net_timeout`   | `number`       | `5`      | The minutes to wait for VMware Tools to report an IP address. 0 skips the wait.                                                                                                                                                                                                                                           |
| `wait_for_guest_net_routable`  | `bool`         | `true`   | Wait for an IP address that is routable through the default gateway.                                                                                                                                                                                                                                                      |
| `ignored_guest_ips`            | `list(string)` | `[]`     | IP addresses and CIDR ranges that the wait for the guest network ignores, such as a container bridge.                                                                                                                                                                                                                     |

## Outputs

| Name                 | Description                                                         |
| -------------------- | ------------------------------------------------------------------- |
| `name`               | The name of the virtual machine.                                    |
| `moid`               | The managed object ID of the virtual machine.                       |
| `uuid`               | The UUID of the virtual machine.                                    |
| `default_ip_address` | The IP address that VMware Tools reports for the virtual machine.   |
| `guest_ip_addresses` | Every IP address that VMware Tools reports for the virtual machine. |
| `power_state`        | The power state of the virtual machine.                             |

The attributes of the object inputs and their checks are in [`variables.tf`](https://github.com/vmware/packer-examples-for-vsphere/blob/develop/terraform/modules/virtual-machine/variables.tf).
