---
icon: material/rocket-launch
---

# Deploy with Terraform

## :material-puzzle: Modules

The `terraform/modules` folder has small modules that each do one thing. You combine them in a root
module to deploy a virtual machine from a machine image that the project built.

The [Terraform reference](../reference/terraform/index.md) describes each module, with its inputs,
outputs, and an example.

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
on each clone. Images built with `vm_sysprep = true` are already generalized; deploy them without
guest customization.

## :material-test-tube: Tests

Each module has tests in its `tests` folder, and `terraform/tests` plans every example with the values
from its `terraform.tfvars.example`. The tests use mocked providers, so they don't need vCenter Server
or HCP Packer. Run them with `terraform test` in the folder of a module, or in `terraform/tests`.
