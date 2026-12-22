<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Module: hcp-packer-image

Looks up the template or content library item that an HCP Packer channel points to, for the `image`
module. A build publishes to HCP Packer when `common_hcp_packer_registry_enabled` is true.

## Usage

```hcl
module "hcp_packer_image" {
  source = "../../modules/hcp-packer-image"

  bucket_name  = "linux-ubuntu-26-04-lts"
  channel_name = "latest"
  region       = "sfo-w01-dc01"
}

module "image" {
  source = "../../modules/image"

  datacenter_id = module.placement.datacenter_id
  template      = module.hcp_packer_image.template
}
```

## Inputs

| Name             | Type     | Default  | Description                                                                                                                                                                                |
| ---------------- | -------- | -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `bucket_name`    | `string` | Required | The name of the HCP Packer bucket, such as linux-ubuntu-24-04-lts.                                                                                                                         |
| `channel_name`   | `string` | Required | The name of the HCP Packer channel, such as latest or production.                                                                                                                          |
| `region`         | `string` | Required | The region of the artifact: the name of the vSphere datacenter that the build published to.                                                                                                |
| `component_type` | `string` | `null`   | The Packer source that built the artifact, such as vsphere-iso.windows-server-standard-core. Needed when a build publishes several artifacts to the same bucket, as the Windows builds do. |

## Outputs

| Name                  | Description                                                                                                                                                                         |
| --------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `template`            | The name of the virtual machine template that the build made, for the template input of the image module.                                                                           |
| `content_library`     | The content library and item that the build published to, for the content_library input of the image module (add type), or null when the build didn't publish to a content library. |
| `version_fingerprint` | The version fingerprint of the artifact, which identifies the build.                                                                                                                |
| `labels`              | The labels of the artifact.                                                                                                                                                         |

The attributes of the object inputs and their checks are in [`variables.tf`](https://github.com/vmware/packer-examples-for-vsphere/blob/develop/terraform/modules/hcp-packer-image/variables.tf).
