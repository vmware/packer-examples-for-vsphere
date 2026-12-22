<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Module: placement

Looks up the datacenter, the resource pool, the datastore or datastore cluster, the networks, the folder,
and the tags by name, and returns their IDs for the `virtual-machine` module.

## Usage

```hcl
module "placement" {
  source = "../../modules/placement"

  datacenter = "sfo-w01-dc01"
  cluster    = "sfo-w01-cl01"
  datastore  = "sfo-w01-cl01-ds-vsan01"
  networks   = ["w01-172.16.100.0"]
  folder     = "workloads"
}
```

## Inputs

| Name                | Type           | Default  | Description                                                                                                                                                                          |
| ------------------- | -------------- | -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `datacenter`        | `string`       | Required | The name of the datacenter.                                                                                                                                                          |
| `cluster`           | `string`       | `null`   | The name of the cluster. The virtual machine goes in the root resource pool of the cluster, unless resource_pool is set.                                                             |
| `resource_pool`     | `string`       | `null`   | The name or path of a resource pool, such as cl01/Resources/workloads. Set this, cluster, or both.                                                                                   |
| `datastore`         | `string`       | `null`   | The name of the datastore. Set this or datastore_cluster.                                                                                                                            |
| `datastore_cluster` | `string`       | `null`   | The name of the datastore cluster, for placement by Storage DRS. Set this or datastore.                                                                                              |
| `networks`          | `list(string)` | Required | The names of the networks (port groups or segments), in the order of the network adapters.                                                                                           |
| `folder`            | `string`       | `null`   | The path of a virtual machine folder, relative to the virtual machine folder of the datacenter, such as `workloads/linux`. The folder must exist. Leave it null for the root folder. |
| `tags`              | `list(object)` | `[]`     | The vSphere tags to look up, by category and name.                                                                                                                                   |

## Outputs

| Name                   | Description                                                                                                                    |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `datacenter_id`        | The managed object ID of the datacenter.                                                                                       |
| `resource_pool_id`     | The managed object ID of the resource pool: resource_pool if set, otherwise the root resource pool of the cluster.             |
| `datastore_id`         | The managed object ID of the datastore, or null with a datastore cluster.                                                      |
| `datastore_cluster_id` | The managed object ID of the datastore cluster, or null with a datastore.                                                      |
| `network_ids`          | The managed object IDs of the networks, in the order of the networks input.                                                    |
| `folder`               | The folder path, relative to the virtual machine folder of the datacenter, for the folder input of the virtual-machine module. |
| `tag_ids`              | The IDs of the tags, in the order of the tags input.                                                                           |

The attributes of the object inputs and their checks are in [`variables.tf`](https://github.com/vmware/packer-examples-for-vsphere/blob/develop/terraform/modules/placement/variables.tf).
