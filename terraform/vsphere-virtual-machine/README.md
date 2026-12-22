<!--
© Broadcom. All Rights Reserved.
The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-2-Clause
-->

# Examples: Virtual Machines

Each folder is a root module that deploys one virtual machine from a machine image that the project
built. The examples cover each combination of source, guest, and image lookup, and call the modules in
`terraform/modules`.

| Example                                                           | Source                       | Guest                        | Image lookup |
| ----------------------------------------------------------------- | ---------------------------- | ---------------------------- | ------------ |
| `content-library-ovf-linux-cloud-init`                            | Content library OVF template | Linux, cloud-init            | Name         |
| `content-library-ovf-linux-cloud-init-hcp-packer`                 | Content library OVF template | Linux, cloud-init            | HCP Packer   |
| `content-library-ovf-linux-guest-customization`                   | Content library OVF template | Linux, guest customization   | Name         |
| `content-library-ovf-linux-guest-customization-hcp-packer`        | Content library OVF template | Linux, guest customization   | HCP Packer   |
| `content-library-ovf-windows-guest-customization`                 | Content library OVF template | Windows, guest customization | Name         |
| `content-library-ovf-windows-guest-customization-hcp-packer`      | Content library OVF template | Windows, guest customization | HCP Packer   |
| `content-library-template-linux-guest-customization-hcp-packer`   | Content library VM template  | Linux, guest customization   | HCP Packer   |
| `content-library-template-windows-guest-customization-hcp-packer` | Content library VM template  | Windows, guest customization | HCP Packer   |
| `template-linux-cloud-init`                                       | Template                     | Linux, cloud-init            | Name         |
| `template-linux-cloud-init-hcp-packer`                            | Template                     | Linux, cloud-init            | HCP Packer   |
| `template-linux-guest-customization`                              | Template                     | Linux, guest customization   | Name         |
| `template-linux-guest-customization-hcp-packer`                   | Template                     | Linux, guest customization   | HCP Packer   |
| `template-windows-guest-customization`                            | Template                     | Windows, guest customization | Name         |
| `template-windows-guest-customization-hcp-packer`                 | Template                     | Windows, guest customization | HCP Packer   |

## Usage

1. Copy the `terraform.tfvars.example` file of the example to `terraform.tfvars` and update the values.
   The `variables.tf` file of the example describes each variable.

2. Initialize, plan, and apply.

   ```shell
   terraform init
   terraform plan -out=tfplan
   terraform apply tfplan
   ```

The examples look up an image by name, or through HCP Packer when the build published to it. A Linux
example with cloud-init needs a template built with `vm_guest_os_cloudinit = true`.

`terraform/tests` plans every example with the values from its `terraform.tfvars.example`, with mocked
providers.
