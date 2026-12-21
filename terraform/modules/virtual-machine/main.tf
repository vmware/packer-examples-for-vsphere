# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# LOCALS
##################################################################################

locals {
  image_disks = var.image.disks

  # The disks of the image come first, merged with the matching entries of var.disks; later entries add disks.
  # One disk is the minimum, so an image without disk facts (a content library item) still gets its system disk.
  disk_count = max(length(local.image_disks), length(var.disks), 1)
  disks = [
    for index in range(local.disk_count) : {
      label             = "disk${index}"
      image_size        = try(local.image_disks[index].size, null)
      size              = try(coalesce(try(var.disks[index].size, null), try(local.image_disks[index].size, null)), null)
      thin_provisioned  = try(coalesce(try(var.disks[index].thin_provisioned, null), try(local.image_disks[index].thin_provisioned, null)), true)
      eagerly_scrub     = try(coalesce(try(var.disks[index].eagerly_scrub, null), try(local.image_disks[index].eagerly_scrub, null)), false)
      datastore_id      = try(var.disks[index].datastore_id, null)
      storage_policy_id = try(var.disks[index].storage_policy_id, null)
      disk_mode         = try(coalesce(try(var.disks[index].disk_mode, null), "persistent"), "persistent")
      # SCSI unit 7 belongs to the controller.
      unit_number = index < 7 ? index : index + 1
    }
  ]

  network_interfaces = [
    for index, nic in var.network_interfaces : {
      network_id   = nic.network_id
      adapter_type = coalesce(nic.adapter_type, try(var.image.network_interface_types[index], null), "vmxnet3")
      mac_address  = nic.mac_address
    }
  ]

  firmware                = try(coalesce(var.firmware, var.image.firmware), null)
  efi_secure_boot_enabled = var.efi_secure_boot_enabled != null ? var.efi_secure_boot_enabled : var.image.efi_secure_boot_enabled
  vtpm_enabled            = coalesce(var.vtpm_enabled, var.image.vtpm, false)

  # Guest customization: one network_interface block for each adapter, empty for DHCP.
  customization_interfaces = var.guest_customization == null ? [] : [
    for index in range(length(var.network_interfaces)) : {
      ipv4_address    = try(split("/", var.guest_customization.network_interfaces[index].ipv4_address)[0], null)
      ipv4_netmask    = try(tonumber(split("/", var.guest_customization.network_interfaces[index].ipv4_address)[1]), null)
      ipv6_address    = try(split("/", var.guest_customization.network_interfaces[index].ipv6_address)[0], null)
      ipv6_netmask    = try(tonumber(split("/", var.guest_customization.network_interfaces[index].ipv6_address)[1]), null)
      dns_server_list = try(var.guest_customization.network_interfaces[index].dns_server_list, [])
      dns_domain      = try(var.guest_customization.network_interfaces[index].dns_domain, null)
    }
  ]
}

##################################################################################
# RESOURCES
##################################################################################

resource "vsphere_virtual_machine" "vm" {
  name                 = var.name
  folder               = var.folder
  resource_pool_id     = var.resource_pool_id
  datastore_id         = var.datastore_id
  datastore_cluster_id = var.datastore_cluster_id
  storage_policy_id    = var.storage_policy_id

  guest_id                = var.image.guest_id
  firmware                = local.firmware
  efi_secure_boot_enabled = local.efi_secure_boot_enabled
  hardware_version        = var.hardware_version
  scsi_type               = var.image.scsi_type
  enable_disk_uuid        = var.enable_disk_uuid

  num_cpus               = var.num_cpus
  num_cores_per_socket   = var.num_cores_per_socket
  memory                 = var.memory
  cpu_hot_add_enabled    = var.cpu_hot_add_enabled
  memory_hot_add_enabled = var.memory_hot_add_enabled

  annotation        = var.annotation
  tags              = var.tag_ids
  custom_attributes = var.custom_attributes
  extra_config      = var.extra_config

  extra_config_reboot_required = var.extra_config_reboot_required

  wait_for_guest_net_timeout  = var.wait_for_guest_net_timeout
  wait_for_guest_net_routable = var.wait_for_guest_net_routable
  ignored_guest_ips           = length(var.ignored_guest_ips) > 0 ? var.ignored_guest_ips : null

  dynamic "network_interface" {
    for_each = local.network_interfaces
    content {
      network_id     = network_interface.value.network_id
      adapter_type   = network_interface.value.adapter_type
      use_static_mac = network_interface.value.mac_address != null
      mac_address    = network_interface.value.mac_address
    }
  }

  dynamic "disk" {
    for_each = local.disks
    content {
      label             = disk.value.label
      size              = disk.value.size
      unit_number       = disk.value.unit_number
      thin_provisioned  = disk.value.thin_provisioned
      eagerly_scrub     = disk.value.eagerly_scrub
      datastore_id      = disk.value.datastore_id
      storage_policy_id = disk.value.storage_policy_id
      disk_mode         = disk.value.disk_mode
    }
  }

  dynamic "vtpm" {
    for_each = local.vtpm_enabled ? [1] : []
    content {}
  }

  clone {
    template_uuid = var.image.id
    linked_clone  = var.linked_clone
    timeout       = var.clone_timeout

    dynamic "customize" {
      for_each = var.guest_customization == null ? [] : [var.guest_customization]
      content {
        ipv4_gateway    = customize.value.ipv4_gateway
        ipv6_gateway    = customize.value.ipv6_gateway
        dns_server_list = customize.value.dns_server_list
        dns_suffix_list = customize.value.dns_suffix_list
        timeout         = customize.value.timeout

        dynamic "linux_options" {
          for_each = customize.value.linux == null ? [] : [customize.value.linux]
          content {
            host_name    = linux_options.value.host_name
            domain       = linux_options.value.domain
            hw_clock_utc = linux_options.value.hw_clock_utc
            time_zone    = linux_options.value.time_zone
            script_text  = linux_options.value.script_text
          }
        }

        dynamic "windows_options" {
          for_each = customize.value.windows == null ? [] : [customize.value.windows]
          content {
            computer_name         = windows_options.value.computer_name
            admin_password        = windows_options.value.admin_password
            workgroup             = windows_options.value.workgroup
            join_domain           = windows_options.value.join_domain
            domain_admin_user     = windows_options.value.domain_admin_user
            domain_admin_password = windows_options.value.domain_admin_password
            domain_ou             = windows_options.value.domain_ou
            full_name             = windows_options.value.full_name
            organization_name     = windows_options.value.organization_name
            product_key           = windows_options.value.product_key
            time_zone             = windows_options.value.time_zone
            auto_logon            = windows_options.value.auto_logon
            auto_logon_count      = windows_options.value.auto_logon_count
            run_once_command_list = windows_options.value.run_once_command_list
          }
        }

        dynamic "network_interface" {
          for_each = local.customization_interfaces
          content {
            ipv4_address    = network_interface.value.ipv4_address
            ipv4_netmask    = network_interface.value.ipv4_netmask
            ipv6_address    = network_interface.value.ipv6_address
            ipv6_netmask    = network_interface.value.ipv6_netmask
            dns_server_list = network_interface.value.dns_server_list
            dns_domain      = network_interface.value.dns_domain
          }
        }
      }
    }
  }

  lifecycle {
    # A new version of the image (a new template or HCP Packer channel assignment) doesn't replace the virtual machine.
    ignore_changes = [
      clone[0].template_uuid,
    ]

    precondition {
      condition     = alltrue([for disk in local.disks : disk.size != null])
      error_message = "Each disk needs a size: a content library image has no disk facts, and a disk after the disks of the image is new."
    }
    precondition {
      condition     = alltrue([for disk in local.disks : disk.image_size == null || try(disk.size >= disk.image_size, false)])
      error_message = "A disk can't be smaller than the matching disk of the image."
    }
    precondition {
      condition     = !coalesce(local.efi_secure_boot_enabled, false) || local.firmware == "efi"
      error_message = "Secure Boot (efi_secure_boot_enabled) needs efi firmware."
    }
    precondition {
      condition     = !local.vtpm_enabled || local.firmware == "efi"
      error_message = "A virtual TPM (vtpm_enabled) needs efi firmware."
    }
  }
}
