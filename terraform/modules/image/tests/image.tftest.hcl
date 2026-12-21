# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# The image output for a template and for a content library item, with a mocked vSphere provider. Run with: terraform test

mock_provider "vsphere" {
  mock_data "vsphere_virtual_machine" {
    defaults = {
      id                      = "vm-100"
      guest_id                = "rhel9_64Guest"
      firmware                = "efi"
      efi_secure_boot_enabled = true
      vtpm                    = false
      scsi_type               = "pvscsi"
      network_interface_types = ["vmxnet3"]
      disks = [
        { label = "Hard disk 1", size = 40, thin_provisioned = true, eagerly_scrub = false, unit_number = 0 },
        { label = "Hard disk 2", size = 10, thin_provisioned = true, eagerly_scrub = false, unit_number = 1 },
      ]
    }
  }
  mock_data "vsphere_content_library_item" {
    defaults = {
      id = "item-1"
    }
  }
}

run "template" {
  command = plan

  variables {
    datacenter_id = "datacenter-1"
    template      = "linux-rocky-10-v0.22.1"
  }

  assert {
    condition     = output.image.type == "template" && output.image.id == "vm-100" && output.image.guest_id == "rhel9_64Guest"
    error_message = "A template image must carry its ID and guest ID."
  }
  assert {
    condition     = jsonencode(output.image.disks) == jsonencode([{ size = 40, thin_provisioned = true, eagerly_scrub = false }, { size = 10, thin_provisioned = true, eagerly_scrub = false }])
    error_message = "A template image must carry its disks in order."
  }
}

run "content_library_item" {
  command = plan

  variables {
    datacenter_id   = "datacenter-1"
    content_library = { library = "lib01", item = "linux-rocky-10", type = "vm-template" }
  }

  assert {
    condition     = output.image.type == "vm-template" && output.image.id == "item-1" && output.image.disks == [] && output.image.guest_id == null
    error_message = "A content library image must carry only its ID and type."
  }
}

run "template_and_library_fail" {
  command = plan
  variables {
    datacenter_id   = "datacenter-1"
    template        = "linux-rocky-10-v0.22.1"
    content_library = { library = "lib01", item = "linux-rocky-10" }
  }
  expect_failures = [var.content_library]
}

run "unknown_item_type_fails" {
  command = plan
  variables {
    datacenter_id   = "datacenter-1"
    content_library = { library = "lib01", item = "linux-rocky-10", type = "iso" }
  }
  expect_failures = [var.content_library]
}
