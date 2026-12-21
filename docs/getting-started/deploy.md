---
icon: material/rocket-launch
---

# Deploy with Terraform

## :material-puzzle: Modules

The `terraform/modules` folder has small modules that each do one thing. You combine them in a root
module to deploy a virtual machine from a machine image that the project built.

| Module             | Purpose                                                                                                     |
| ------------------ | ----------------------------------------------------------------------------------------------------------- |
| `placement`        | Looks up the datacenter, resource pool, datastore or datastore cluster, networks, folder, and tags by name. |
| `hcp-packer-image` | Looks up the template or content library item that an HCP Packer channel points to.                         |
| `image`            | Looks up a template or a content library item, and the hardware of a template.                              |
| `cloud-init`       | Renders the cloud-init metadata and user data for the VMware datasource.                                    |
| `virtual-machine`  | Clones the image, with guest customization for Linux or Windows, or with cloud-init.                        |

Only `placement`, `image`, and `hcp-packer-image` read from vCenter Server or HCP Packer. The
`virtual-machine` module takes IDs, so you can pass IDs from your own data sources or other modules
instead.

The modules set only the minimum provider versions they need. Set the range of provider versions
you accept in your root module, as the examples do.

The `virtual-machine` module supports:

- A template or a content library item (OVF template or virtual machine template). A clone of a
  template keeps its guest ID, firmware, Secure Boot, virtual TPM, SCSI controller, adapter type, and
  disks, unless you set them.
- Several network adapters, each with a static MAC address if you need one.
- Disks: grow the disks of the image, add disks (with their own datastore, storage policy, and disk
  mode), and a datastore cluster for Storage DRS.
- Guest customization for Linux and Windows, with static IPv4 and IPv6 addresses or DHCP for each
  adapter, joining an Active Directory domain or a workgroup, and run-once commands.
- cloud-init, through the `extra_config` output of the `cloud-init` module.
- Linked clones, tags, custom attributes, notes, CPU and memory hot add, and the virtual hardware
  version.

Each input is checked when you plan, so a mistake such as a gateway outside the network of the
address, a Windows computer name longer than 15 characters, or a disk smaller than the disk of the
image fails before anything is created.

???+ note "Changing the image"

    The `virtual-machine` module ignores changes to the image after the virtual machine is created. A
    new template, or a new HCP Packer channel assignment, applies to new virtual machines only.

## :material-file-code: Examples

The `terraform/vsphere-virtual-machine` folder has an example for each combination of source (a
template, a content library OVF template, or a content library virtual machine template), guest
(Linux with cloud-init, Linux with guest customization, or Windows with guest customization), and
image lookup (by name, or through HCP Packer). Each example calls the modules.

1. Copy the `terraform.tfvars.example` file of the example to `terraform.tfvars` and update the
   values.

2. Initialize, plan, and apply.

      ```shell
      terraform init
      terraform plan -out=tfplan
      terraform apply tfplan
      ```

This root module deploys a Linux virtual machine from a template with cloud-init, a second network
adapter, and a data disk:

```hcl
module "placement" {
  source = "../../modules/placement"

  datacenter = "sfo-w01-dc01"
  cluster    = "sfo-w01-cl01"
  datastore  = "sfo-w01-cl01-ds-vsan01"
  networks   = ["w01-172.16.100.0", "w01-172.16.200.0"]
  folder     = "workloads"
}

module "image" {
  source = "../../modules/image"

  datacenter_id = module.placement.datacenter_id
  template      = "linux-ubuntu-26.04-lts-v0.22.1"
}

module "cloud_init" {
  source = "../../modules/cloud-init"

  hostname = "app01"
  ethernets = [
    { name = "ens33", ipv4_address = "172.16.100.192/24", ipv4_gateway = "172.16.100.1" },
    { name = "ens34", ipv4_address = "172.16.200.192/24" },
  ]
  dns_servers = ["172.16.11.4", "172.16.11.5"]
  dns_search  = ["example.com"]
  users = [{
    name                = "terraform"
    ssh_authorized_keys = [file("~/.ssh/id_ed25519.pub")]
  }]
}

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
    {},              # The system disk of the template, at its size.
    { size = 100 },  # A new data disk.
  ]
  extra_config = module.cloud_init.extra_config
}
```

For Windows, set `guest_customization` instead of `extra_config`:

```hcl
  guest_customization = {
    windows = {
      computer_name         = "app01"
      admin_password        = var.admin_password
      join_domain           = "example.com"
      domain_admin_user     = var.domain_admin_username
      domain_admin_password = var.domain_admin_password
    }
    network_interfaces = [{ ipv4_address = "172.16.100.10/24" }]
    ipv4_gateway       = "172.16.100.1"
    dns_server_list    = ["172.16.11.4", "172.16.11.5"]
    dns_suffix_list    = ["example.com"]
  }
```

The Windows images aren't generalized, so deploy them with guest customization, which runs Sysprep
on each clone.

## :material-test-tube: Tests

Each module has tests in its `tests` folder, and `terraform/tests` plans every example with the values
from its `terraform.tfvars.example`. The tests use mocked providers, so they don't need vCenter Server
or HCP Packer. Run them with `terraform test` in the folder of a module, or in `terraform/tests`.
