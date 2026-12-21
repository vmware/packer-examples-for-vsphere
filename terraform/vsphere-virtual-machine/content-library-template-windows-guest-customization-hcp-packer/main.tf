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

  bucket_name    = var.hcp_packer_bucket_name
  channel_name   = var.hcp_packer_channel
  region         = var.vsphere_datacenter
  component_type = var.hcp_packer_component_type
}

module "image" {
  source = "../../modules/image"

  datacenter_id   = module.placement.datacenter_id
  content_library = merge(module.hcp_packer_image.content_library, { type = "vm-template" })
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

  guest_customization = {
    windows = {
      computer_name         = var.vm_name
      admin_password        = var.vm_admin_password
      join_domain           = var.domain
      domain_admin_user     = var.domain_admin_username
      domain_admin_password = var.domain_admin_password
    }
    network_interfaces = [{ ipv4_address = "${var.vm_ipv4_address}/${var.vm_ipv4_netmask}" }]
    ipv4_gateway       = var.vm_ipv4_gateway
    dns_server_list    = var.vm_dns_server_list
    dns_suffix_list    = var.vm_dns_suffix_list
  }
}
