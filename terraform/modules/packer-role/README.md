<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Module: packer-role

Creates a vCenter Server role with the privileges that the Packer builds need. The `vsphere-role`
example calls it.

The module doesn't assign permissions, because the `vsphere_entity_permissions` resource of the
provider manages every permission on an object and removes the ones it didn't create.

## Usage

```hcl
module "packer_role" {
  source = "../modules/packer-role"

  name                  = "Packer to vSphere Integration"
  additional_privileges = ["Cryptographer.EncryptNew"]
}
```

## Inputs

| Name                    | Type           | Default                           | Description                                                                                                                              |
| ----------------------- | -------------- | --------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| `name`                  | `string`       | `"Packer to vSphere Integration"` | The name of the role.                                                                                                                    |
| `privileges`            | `list(string)` | `null`                            | The privileges of the role, which replace the privileges that the builds need. Leave it null to use the privileges that the builds need. |
| `additional_privileges` | `list(string)` | `[]`                              | Privileges to add to the privileges of the role, such as Cryptographer.EncryptNew for encrypted builds.                                  |

## Outputs

| Name         | Description                                                                            |
| ------------ | -------------------------------------------------------------------------------------- |
| `id`         | The ID of the role.                                                                    |
| `name`       | The name of the role.                                                                  |
| `privileges` | The privileges of the role, sorted, without the System privileges that every role has. |

The attributes of the object inputs and their checks are in [`variables.tf`](https://github.com/vmware/packer-examples-for-vsphere/blob/develop/terraform/modules/packer-role/variables.tf).
