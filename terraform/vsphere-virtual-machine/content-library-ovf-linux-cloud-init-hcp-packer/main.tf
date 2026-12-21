# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause
##################################################################################
# PROVIDERS
##################################################################################

provider "vsphere" {
  vsphere_server       = var.vsphere_server
  user                 = var.vsphere_username
  password             = var.vsphere_password
  allow_unverified_ssl = var.vsphere_insecure
}

##################################################################################
# MODULES
##################################################################################

module "placement" {
  source = "../../modules/placement"

  datacenter = var.vsphere_datacenter
  cluster    = var.vsphere_cluster
  datastore  = var.vsphere_datastore
  networks   = [var.vsphere_network]
  folder     = var.vsphere_folder
}

module "hcp_packer_image" {
  source = "../../modules/hcp-packer-image"

  bucket_name  = var.hcp_packer_bucket_name
  channel_name = var.hcp_packer_channel
  region       = var.vsphere_datacenter
}

module "image" {
  source = "../../modules/image"

  datacenter_id   = module.placement.datacenter_id
  content_library = merge(module.hcp_packer_image.content_library, { type = "ovf" })
}

module "cloud_init" {
  source = "../../modules/cloud-init"

  hostname = var.vm_name
  ethernets = [{
    name         = var.vm_network_interface
    ipv4_address = var.vm_ipv4_address
    ipv4_gateway = var.vm_ipv4_gateway
  }]
  dns_servers = var.vm_dns_servers
  dns_search  = var.vm_dns_search
  users = [{
    name                = var.vm_username
    password_encrypted  = var.vm_password_encrypted
    ssh_authorized_keys = var.vm_ssh_authorized_keys
    groups              = ["sudo"]
    primary_group       = "users"
  }]
}

module "virtual_machine" {
  source = "../../modules/virtual-machine"

  name                    = var.vm_name
  folder                  = module.placement.folder
  resource_pool_id        = module.placement.resource_pool_id
  datastore_id            = module.placement.datastore_id
  image                   = module.image.image
  num_cpus                = var.vm_cpus
  memory                  = var.vm_memory
  firmware                = var.vm_firmware
  efi_secure_boot_enabled = var.vm_efi_secure_boot_enabled
  network_interfaces      = [{ network_id = module.placement.network_ids[0] }]
  disks                   = [{ size = var.vm_disk_size }]
  extra_config            = module.cloud_init.extra_config
}
