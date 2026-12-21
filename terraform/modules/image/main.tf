# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# DATA SOURCES
##################################################################################

data "vsphere_virtual_machine" "template" {
  count         = var.template != null ? 1 : 0
  name          = var.template
  datacenter_id = var.datacenter_id
}

data "vsphere_content_library" "library" {
  count = var.content_library != null ? 1 : 0
  name  = var.content_library.library
}

data "vsphere_content_library_item" "item" {
  count      = var.content_library != null ? 1 : 0
  name       = var.content_library.item
  type       = var.content_library.type
  library_id = data.vsphere_content_library.library[0].id
}

##################################################################################
# LOCALS
##################################################################################

locals {
  # A template supplies its hardware, so a clone matches it; a content library item supplies only its ID.
  image = var.template != null ? {
    id                      = data.vsphere_virtual_machine.template[0].id
    type                    = "template"
    guest_id                = data.vsphere_virtual_machine.template[0].guest_id
    firmware                = data.vsphere_virtual_machine.template[0].firmware
    efi_secure_boot_enabled = data.vsphere_virtual_machine.template[0].efi_secure_boot_enabled
    vtpm                    = data.vsphere_virtual_machine.template[0].vtpm
    scsi_type               = data.vsphere_virtual_machine.template[0].scsi_type
    network_interface_types = data.vsphere_virtual_machine.template[0].network_interface_types
    disks = [
      for disk in data.vsphere_virtual_machine.template[0].disks : {
        size             = disk.size
        thin_provisioned = disk.thin_provisioned
        eagerly_scrub    = disk.eagerly_scrub
      }
    ]
    } : {
    id                      = data.vsphere_content_library_item.item[0].id
    type                    = var.content_library.type
    guest_id                = null
    firmware                = null
    efi_secure_boot_enabled = null
    vtpm                    = null
    scsi_type               = null
    network_interface_types = []
    disks                   = []
  }
}
