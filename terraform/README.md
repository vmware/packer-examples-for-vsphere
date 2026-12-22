<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Terraform

The `terraform` folder has modules, and examples that call them, to deploy virtual machines from the
machine images that the project builds.

## Modules

The modules in `terraform/modules` each do one thing. You combine them in a root module.

| Module             | Purpose                                                                                                     |
| ------------------ | ----------------------------------------------------------------------------------------------------------- |
| `placement`        | Looks up the datacenter, resource pool, datastore or datastore cluster, networks, folder, and tags by name. |
| `image`            | Looks up a template or a content library item, and the hardware of a template.                              |
| `hcp-packer-image` | Looks up the template or content library item that an HCP Packer channel points to.                         |
| `cloud-init`       | Renders the cloud-init metadata and user data for the VMware datasource.                                    |
| `virtual-machine`  | Clones the image, with guest customization for Linux or Windows, or with cloud-init.                        |
| `packer-role`      | Creates the vCenter Server role with the privileges that the Packer builds need.                            |

Only `placement`, `image`, and `hcp-packer-image` read from vCenter Server or HCP Packer. The
`virtual-machine` module takes IDs, so you can pass IDs from your own data sources instead.

The modules set only the minimum provider versions they need. Set the range of provider versions you
accept in your root module, as the examples do.

## Examples

| Folder                    | Purpose                                                                    |
| ------------------------- | -------------------------------------------------------------------------- |
| `vsphere-virtual-machine` | A virtual machine for each combination of source, guest, and image lookup. |
| `vsphere-role`            | The vCenter Server role for the Packer builds.                             |

## Tests

Each module has tests in its `tests` folder, and `terraform/tests` plans every example with the values
from its `terraform.tfvars.example`. The tests use mocked providers, so they don't need vCenter Server or
HCP Packer. Run `terraform test` in the folder of a module, or in `terraform/tests`.
