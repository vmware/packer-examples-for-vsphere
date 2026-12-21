# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

provider "vsphere" {
  vsphere_server       = var.vsphere_server
  user                 = var.vsphere_username
  password             = var.vsphere_password
  allow_unverified_ssl = var.vsphere_insecure
}

data "vsphere_datacenter" "datacenter" {
  name = var.vsphere_datacenter
}

data "vsphere_network" "network" {
  name          = var.vsphere_network
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

data "vsphere_compute_cluster" "cluster" {
  name          = var.vsphere_cluster
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

data "vsphere_datastore" "datastore" {
  name          = var.vsphere_datastore
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

data "hcp_packer_artifact" "image" {
  bucket_name  = var.hcp_packer_bucket_name
  channel_name = var.hcp_packer_channel
  platform     = "vsphere"
  region       = var.vsphere_datacenter
}

data "vsphere_virtual_machine" "template" {
  name          = data.hcp_packer_artifact.image.external_identifier
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

locals {
  # The cloud-init network configuration and user data, rendered from the variables.
  metadata = templatefile("${path.module}/metadata.yml.tftpl", {
    hostname     = var.vm_name
    interface    = var.vm_network_interface
    ipv4_address = var.vm_ipv4_address
    ipv4_gateway = var.vm_ipv4_gateway
    dns_servers  = var.vm_dns_servers
    dns_search   = var.vm_dns_search
  })
  userdata = templatefile("${path.module}/userdata.yml.tftpl", {
    username            = var.vm_username
    password_encrypted  = var.vm_password_encrypted
    ssh_authorized_keys = var.vm_ssh_authorized_keys
  })
}

resource "vsphere_virtual_machine" "vm" {
  name                    = var.vm_name
  folder                  = var.vsphere_folder
  num_cpus                = var.vm_cpus
  memory                  = var.vm_memory
  firmware                = var.vm_firmware
  efi_secure_boot_enabled = var.vm_efi_secure_boot_enabled
  guest_id                = data.vsphere_virtual_machine.template.guest_id
  datastore_id            = data.vsphere_datastore.datastore.id
  resource_pool_id        = data.vsphere_compute_cluster.cluster.resource_pool_id
  network_interface {
    network_id = data.vsphere_network.network.id
  }
  disk {
    label            = "disk0"
    size             = data.vsphere_virtual_machine.template.disks[0].size
    eagerly_scrub    = data.vsphere_virtual_machine.template.disks[0].eagerly_scrub
    thin_provisioned = data.vsphere_virtual_machine.template.disks[0].thin_provisioned
  }
  clone {
    template_uuid = data.vsphere_virtual_machine.template.id
  }
  lifecycle {
    ignore_changes = [
      clone[0].template_uuid,
    ]
  }
  extra_config = {
    "guestinfo.metadata"          = base64encode(local.metadata)
    "guestinfo.metadata.encoding" = "base64"
    "guestinfo.userdata"          = base64encode(local.userdata)
    "guestinfo.userdata.encoding" = "base64"
  }
}
