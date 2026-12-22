<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Example: vSphere Role

Creates the vCenter Server role with the privileges that the Packer builds need, through the
`packer-role` module. It doesn't assign permissions: assign the role to the build account as a
global permission, as the privileges page of the documentation describes.

## Usage

1. Copy `terraform.tfvars.example` to `terraform.tfvars` and update the values.

2. Initialize, plan, and apply.

   ```shell
   terraform init
   terraform plan -out=tfplan
   terraform apply tfplan
   ```

## Inputs

| Name                                   | Type           | Default                           | Description                                                                                                       |
| -------------------------------------- | -------------- | --------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| `vsphere_server`                       | `string`       | Required                          | The fully qualified domain name or IP address of the vCenter Server instance. (e.g. sfo-m01-vc01.sfo.example.com) |
| `vsphere_username`                     | `string`       | Required                          | The username to login to the vCenter Server instance. (e.g. `administrator@vsphere.local`)                        |
| `vsphere_password`                     | `string`       | Required                          | The password for the login to the vCenter Server instance.                                                        |
| `vsphere_insecure`                     | `bool`         | `false`                           | Set to true for self-signed certificates.                                                                         |
| `packer_vsphere_role`                  | `string`       | `"Packer to vSphere Integration"` | The name of the custom role for HashiCorp Packer.                                                                 |
| `packer_vsphere_additional_privileges` | `list(string)` | `[]`                              | Privileges to add to the privileges that the builds need. (e.g. ["Cryptographer.EncryptNew"])                     |

## Outputs

| Name              | Description                 |
| ----------------- | --------------------------- |
| `role_id`         | The ID of the role.         |
| `role_name`       | The name of the role.       |
| `role_privileges` | The privileges of the role. |
