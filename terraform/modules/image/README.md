<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Module: image

Looks up a virtual machine template or a content library item. For a template, it also returns the
hardware of the template, which the `virtual-machine` module keeps unless you set it.

## Usage

```hcl
module "image" {
  source = "../../modules/image"

  datacenter_id = module.placement.datacenter_id
  template      = "linux-ubuntu-26.04-lts-v0.22.1"
}
```

The `content_library` input has the `library`, `item`, and `type` attributes.

## Inputs

| Name              | Type     | Default  | Description                                                                                                                                         |
| ----------------- | -------- | -------- | --------------------------------------------------------------------------------------------------------------------------------------------------- |
| `datacenter_id`   | `string` | Required | The managed object ID of the datacenter that holds the template, such as the datacenter_id output of the placement module.                          |
| `template`        | `string` | `null`   | The name or inventory path of a virtual machine template, such as linux-ubuntu-24.04-lts-v0.22.1. Set this or content_library.                      |
| `content_library` | `object` | `null`   | The content library and the name of the item. type is ovf for an OVF template, or vm-template for a virtual machine template. Set this or template. |

## Outputs

| Name    | Description                                                                                                   |
| ------- | ------------------------------------------------------------------------------------------------------------- |
| `image` | The image for the image input of the virtual-machine module: its ID and type, and the hardware of a template. |

The attributes of the object inputs and their checks are in [`variables.tf`](https://github.com/vmware/packer-examples-for-vsphere/blob/develop/terraform/modules/image/variables.tf).
