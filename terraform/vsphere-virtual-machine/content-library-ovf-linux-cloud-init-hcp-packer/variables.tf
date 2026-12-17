# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# VARIABLES
##################################################################################

# Credentials

variable "vsphere_server" {
  type = string
  validation {
    condition     = length(trimspace(var.vsphere_server)) > 0 && !can(regex("^[a-z]+://", var.vsphere_server))
    error_message = "The vsphere_server must be the FQDN or IP address of vCenter Server, without https://."
  }
}

variable "vsphere_username" {
  type      = string
  sensitive = true
}

variable "vsphere_password" {
  type      = string
  sensitive = true
}

variable "vsphere_insecure" {
  type    = bool
  default = false
}

# vSphere Settings

variable "vsphere_datacenter" {
  type = string
}

variable "vsphere_cluster" {
  type = string
}

variable "vsphere_datastore" {
  type = string
}

variable "vsphere_folder" {
  type = string
}

variable "vsphere_network" {
  type = string
}

# HCP Packer Settings

variable "hcp_packer_bucket_name" {
  type = string
}

variable "hcp_packer_channel" {
  type = string
}

# Virtual Machine Settings

variable "vm_name" {
  type = string
  validation {
    condition     = length(var.vm_name) >= 1 && length(var.vm_name) <= 80
    error_message = "The vm_name must be 1 to 80 characters."
  }
}

variable "vm_cpus" {
  type = number
  validation {
    condition     = var.vm_cpus >= 1 && floor(var.vm_cpus) == var.vm_cpus
    error_message = "The vm_cpus must be a whole number of 1 or more."
  }
}

variable "vm_memory" {
  type = number
  validation {
    condition     = var.vm_memory >= 4 && var.vm_memory % 4 == 0
    error_message = "The vm_memory is in MB and must be a multiple of 4, such as 4096."
  }
}

variable "vm_disk_size" {
  type = number
  validation {
    condition     = var.vm_disk_size >= 1 && floor(var.vm_disk_size) == var.vm_disk_size
    error_message = "The vm_disk_size is in GB and must be a whole number of 1 or more."
  }
}

variable "vm_firmware" {
  type = string
  validation {
    condition     = contains(["bios", "efi"], var.vm_firmware)
    error_message = "The vm_firmware must be bios or efi. Use vm_efi_secure_boot_enabled for Secure Boot."
  }
}

variable "vm_efi_secure_boot_enabled" {
  type = bool
  validation {
    condition     = !var.vm_efi_secure_boot_enabled || var.vm_firmware == "efi"
    error_message = "Secure Boot (vm_efi_secure_boot_enabled = true) requires vm_firmware = \"efi\"."
  }
}
