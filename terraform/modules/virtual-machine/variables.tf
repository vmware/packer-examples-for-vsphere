# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# VARIABLES
##################################################################################

# Placement

variable "name" {
  type        = string
  description = "The name of the virtual machine in vSphere."
  validation {
    condition     = length(var.name) >= 1 && length(var.name) <= 80
    error_message = "The name must be 1 to 80 characters."
  }
}

variable "folder" {
  type        = string
  description = "The path of the virtual machine folder, relative to the virtual machine folder of the datacenter, such as workloads/linux. Leave it null for the root folder."
  default     = null
}

variable "resource_pool_id" {
  type        = string
  description = "The managed object ID of the resource pool, such as the resource_pool_id output of the placement module."
}

variable "datastore_id" {
  type        = string
  description = "The managed object ID of the datastore. Set this or datastore_cluster_id."
  default     = null
}

variable "datastore_cluster_id" {
  type        = string
  description = "The managed object ID of the datastore cluster, for placement by Storage DRS. Set this or datastore_id."
  default     = null
  validation {
    condition     = (var.datastore_id == null) != (var.datastore_cluster_id == null)
    error_message = "Set either datastore_id or datastore_cluster_id."
  }
}

variable "storage_policy_id" {
  type        = string
  description = "The ID of the storage policy for the virtual machine home. Leave it null for the datastore default."
  default     = null
}

# Image

variable "image" {
  type = object({
    id                      = string
    type                    = string
    guest_id                = optional(string)
    firmware                = optional(string)
    efi_secure_boot_enabled = optional(bool)
    vtpm                    = optional(bool)
    scsi_type               = optional(string)
    network_interface_types = optional(list(string), [])
    disks = optional(list(object({
      size             = number
      thin_provisioned = bool
      eagerly_scrub    = bool
    })), [])
  })
  description = "The image to clone, such as the image output of the image module. A template supplies its own hardware settings; a content library item supplies only its ID."
  validation {
    condition     = contains(["template", "ovf", "vm-template"], var.image.type)
    error_message = "The image type must be template, ovf, or vm-template."
  }
}

variable "linked_clone" {
  type        = bool
  description = "Create a linked clone from the latest snapshot of the template. Only for a template image with one snapshot."
  default     = false
  validation {
    condition     = !var.linked_clone || var.image.type == "template"
    error_message = "A linked clone needs a template image, not a content library item."
  }
}

variable "clone_timeout" {
  type        = number
  description = "The minutes to wait for the clone to complete."
  default     = 30
}

# Hardware

variable "num_cpus" {
  type        = number
  description = "The number of virtual processors."
  validation {
    condition     = var.num_cpus >= 1 && floor(var.num_cpus) == var.num_cpus
    error_message = "The num_cpus must be a whole number of 1 or more."
  }
}

variable "num_cores_per_socket" {
  type        = number
  description = "The number of cores in each virtual socket. Leave it null for one core per socket."
  default     = null
  validation {
    condition     = var.num_cores_per_socket == null || try(var.num_cores_per_socket >= 1 && var.num_cpus % var.num_cores_per_socket == 0, false)
    error_message = "The num_cores_per_socket must divide num_cpus evenly."
  }
}

variable "memory" {
  type        = number
  description = "The memory in MB, such as 4096."
  validation {
    condition     = var.memory >= 4 && var.memory % 4 == 0
    error_message = "The memory is in MB and must be a multiple of 4, such as 4096."
  }
}

variable "cpu_hot_add_enabled" {
  type        = bool
  description = "Allow virtual processors to be added while the virtual machine is on."
  default     = false
}

variable "memory_hot_add_enabled" {
  type        = bool
  description = "Allow memory to be added while the virtual machine is on."
  default     = false
}

variable "firmware" {
  type        = string
  description = "The firmware, bios or efi. Leave it null to keep the firmware of a template image."
  default     = null
  validation {
    condition     = var.firmware == null || contains(["bios", "efi"], coalesce(var.firmware, "bios"))
    error_message = "The firmware must be bios or efi. Use efi_secure_boot_enabled for Secure Boot."
  }
}

variable "efi_secure_boot_enabled" {
  type        = bool
  description = "Turn on UEFI Secure Boot. Needs efi firmware. Leave it null to keep the setting of a template image."
  default     = null
}

variable "vtpm_enabled" {
  type        = bool
  description = "Add a virtual TPM, as Windows 11 needs. Needs efi firmware and a key provider in vCenter. Leave it null to keep the setting of a template image."
  default     = null
}

variable "hardware_version" {
  type        = number
  description = "The virtual hardware version to upgrade to, such as 21. Leave it null to keep the version of the image."
  default     = null
}

variable "enable_disk_uuid" {
  type        = bool
  description = "Expose the disk UUIDs to the guest (disk.EnableUUID), which some storage drivers need."
  default     = null
}

# Network

variable "network_interfaces" {
  type = list(object({
    network_id   = string
    adapter_type = optional(string)
    mac_address  = optional(string)
  }))
  description = "The network adapters, in order. adapter_type defaults to the adapter of a template image, or vmxnet3. Set mac_address for a static MAC address."
  validation {
    condition     = length(var.network_interfaces) >= 1 && length(var.network_interfaces) <= 10
    error_message = "Set 1 to 10 network_interfaces."
  }
  validation {
    condition     = alltrue([for nic in var.network_interfaces : nic.adapter_type == null || contains(["vmxnet3", "e1000e", "e1000", "sriov", "vmxnet3vrdma"], coalesce(nic.adapter_type, "vmxnet3"))])
    error_message = "Each adapter_type must be vmxnet3, e1000e, e1000, sriov, or vmxnet3vrdma."
  }
}

# Storage

variable "disks" {
  type = list(object({
    size              = optional(number)
    thin_provisioned  = optional(bool)
    eagerly_scrub     = optional(bool)
    datastore_id      = optional(string)
    storage_policy_id = optional(string)
    disk_mode         = optional(string)
  }))
  description = <<-EOT
    The virtual disks, in order. The first entries match the disks of the image and can grow them, but not shrink them;
    a null size keeps the size of the image. Entries after the disks of the image add new disks, and need a size.
    A content library image has no disk facts, so each entry needs a size. Sizes are in GB.
  EOT
  default     = []
  validation {
    condition     = length(var.disks) <= 15
    error_message = "Set at most 15 disks: one SCSI controller has 15 units."
  }
  validation {
    condition     = alltrue([for disk in var.disks : disk.size == null || try(disk.size >= 1 && floor(disk.size) == disk.size, false)])
    error_message = "Each disk size is in GB and must be a whole number of 1 or more."
  }
  validation {
    condition     = alltrue([for disk in var.disks : disk.disk_mode == null || contains(["persistent", "nonpersistent", "undoable", "independent_persistent", "independent_nonpersistent", "append"], coalesce(disk.disk_mode, "persistent"))])
    error_message = "Each disk_mode must be persistent, nonpersistent, undoable, independent_persistent, independent_nonpersistent, or append."
  }
}

# Guest Customization

variable "guest_customization" {
  type = object({
    linux = optional(object({
      host_name    = string
      domain       = string
      hw_clock_utc = optional(bool, true)
      time_zone    = optional(string)
      script_text  = optional(string)
    }))
    windows = optional(object({
      computer_name         = string
      admin_password        = optional(string)
      workgroup             = optional(string)
      join_domain           = optional(string)
      domain_admin_user     = optional(string)
      domain_admin_password = optional(string)
      domain_ou             = optional(string)
      full_name             = optional(string, "Administrator")
      organization_name     = optional(string, "Managed by Terraform")
      product_key           = optional(string)
      time_zone             = optional(number, 85)
      auto_logon            = optional(bool, false)
      auto_logon_count      = optional(number, 1)
      run_once_command_list = optional(list(string), [])
    }))
    network_interfaces = optional(list(object({
      ipv4_address    = optional(string)
      ipv6_address    = optional(string)
      dns_server_list = optional(list(string), [])
      dns_domain      = optional(string)
    })), [])
    ipv4_gateway    = optional(string)
    ipv6_gateway    = optional(string)
    dns_server_list = optional(list(string), [])
    dns_suffix_list = optional(list(string), [])
    timeout         = optional(number, 10)
  })
  description = <<-EOT
    The vSphere guest customization: set linux or windows. network_interfaces match the network adapters in order;
    an adapter without an entry, or with a null ipv4_address, uses DHCP. Addresses use prefix notation, such as
    172.16.100.10/24. Leave it null to skip guest customization, as with cloud-init.
  EOT
  default     = null
  validation {
    condition     = var.guest_customization == null || try((var.guest_customization.linux == null) != (var.guest_customization.windows == null), false)
    error_message = "Set either guest_customization.linux or guest_customization.windows."
  }
  validation {
    condition = var.guest_customization == null || try(alltrue([
      for nic in var.guest_customization.network_interfaces :
      (nic.ipv4_address == null || can(cidrnetmask(nic.ipv4_address))) && (nic.ipv6_address == null || can(cidrhost(nic.ipv6_address, 0)) && strcontains(coalesce(nic.ipv6_address, ":"), ":"))
    ]), false)
    error_message = "Each ipv4_address and ipv6_address must have a prefix length, such as 172.16.100.10/24."
  }
  validation {
    condition     = var.guest_customization == null || try(length(var.guest_customization.network_interfaces) <= length(var.network_interfaces), false)
    error_message = "Set at most one guest_customization.network_interfaces entry for each network adapter."
  }
  validation {
    condition = var.guest_customization == null || try(
      var.guest_customization.ipv4_gateway == null || anytrue([
        for nic in var.guest_customization.network_interfaces :
        nic.ipv4_address != null && try(cidrhost("${var.guest_customization.ipv4_gateway}/${split("/", nic.ipv4_address)[1]}", 0) == cidrhost(nic.ipv4_address, 0), false)
      ]),
    false)
    error_message = "The guest_customization.ipv4_gateway must be in the network of a static ipv4_address."
  }
  validation {
    condition = var.guest_customization == null || try(var.guest_customization.linux == null, true) || try(
      can(regex("^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$", var.guest_customization.linux.host_name)),
    false)
    error_message = "The guest_customization.linux.host_name must be 1 to 63 letters, numbers, or hyphens, and can't start or end with a hyphen."
  }
  validation {
    condition = var.guest_customization == null || try(var.guest_customization.windows == null, true) || try(
      length(var.guest_customization.windows.computer_name) <= 15 && can(regex("^[A-Za-z0-9-]+$", var.guest_customization.windows.computer_name)),
    false)
    error_message = "The guest_customization.windows.computer_name must be 1 to 15 letters, numbers, or hyphens (the NetBIOS limit)."
  }
  validation {
    condition = var.guest_customization == null || try(var.guest_customization.windows == null, true) || try(
      var.guest_customization.windows.join_domain == null ? true : (
        var.guest_customization.windows.workgroup == null &&
        var.guest_customization.windows.domain_admin_user != null &&
        var.guest_customization.windows.domain_admin_password != null
      ),
    false)
    error_message = "With guest_customization.windows.join_domain, set domain_admin_user and domain_admin_password, and leave workgroup null."
  }
}

# Guest Data and Metadata

variable "extra_config" {
  type        = map(string)
  description = "Advanced settings (extraConfig), such as the extra_config output of the cloud-init module for the VMware datasource."
  default     = {}
}

variable "extra_config_reboot_required" {
  type        = bool
  description = "Restart the virtual machine when extra_config changes. The guestinfo settings of cloud-init don't need a restart, and cloud-init reads them only when the instance ID changes."
  default     = false
}

variable "annotation" {
  type        = string
  description = "The notes of the virtual machine."
  default     = null
}

variable "tag_ids" {
  type        = list(string)
  description = "The IDs of the vSphere tags to attach, such as the tag_ids output of the placement module."
  default     = []
}

variable "custom_attributes" {
  type        = map(string)
  description = "The custom attribute values, keyed by custom attribute ID."
  default     = {}
}

# Power and Guest Network

variable "wait_for_guest_net_timeout" {
  type        = number
  description = "The minutes to wait for VMware Tools to report an IP address. 0 skips the wait."
  default     = 5
}

variable "wait_for_guest_net_routable" {
  type        = bool
  description = "Wait for an IP address that is routable through the default gateway."
  default     = true
}

variable "ignored_guest_ips" {
  type        = list(string)
  description = "IP addresses and CIDR ranges that the wait for the guest network ignores, such as a container bridge."
  default     = []
}
