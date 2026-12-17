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

variable "hcp_packer_component_type" {
  type        = string
  description = "The Packer source that built the artifact. A Windows build publishes one artifact for each edition and experience to the same bucket."
}

# Virtual Machine Settings

variable "vm_name" {
  type = string
  validation {
    condition     = can(regex("^[A-Za-z0-9-]{1,15}$", var.vm_name))
    error_message = "The vm_name is also the Windows computer name, so it must be 1 to 15 letters, numbers, or hyphens."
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

variable "vm_ipv4_address" {
  type = string
  validation {
    condition     = can(regex("^((25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])\\.){3}(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])$", var.vm_ipv4_address))
    error_message = "The vm_ipv4_address must be an IPv4 address, such as 172.16.100.10."
  }
}

variable "vm_ipv4_netmask" {
  type = number
  validation {
    condition     = var.vm_ipv4_netmask >= 1 && var.vm_ipv4_netmask <= 32 && floor(var.vm_ipv4_netmask) == var.vm_ipv4_netmask
    error_message = "The vm_ipv4_netmask is a prefix length from 1 to 32, such as 24."
  }
}

variable "vm_ipv4_gateway" {
  type = string
  validation {
    condition     = can(regex("^((25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])\\.){3}(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])$", var.vm_ipv4_gateway)) && try(cidrhost("${var.vm_ipv4_gateway}/${var.vm_ipv4_netmask}", 0) == cidrhost("${var.vm_ipv4_address}/${var.vm_ipv4_netmask}", 0), false)
    error_message = "The vm_ipv4_gateway must be an IPv4 address in the same network as vm_ipv4_address and vm_ipv4_netmask."
  }
}

variable "vm_dns_suffix_list" {
  type = list(string)
}

variable "vm_dns_server_list" {
  type = list(string)
  validation {
    condition     = alltrue([for server in var.vm_dns_server_list : can(regex("^((25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])\\.){3}(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])$", server))])
    error_message = "Each server in vm_dns_server_list must be an IPv4 address."
  }
}

variable "domain" {
  type = string
}

variable "domain_admin_username" {
  type        = string
  description = "The username of an account that can join the virtual machine to the domain."
  sensitive   = true
}

variable "domain_admin_password" {
  type        = string
  description = "The password of the account that joins the virtual machine to the domain."
  sensitive   = true
}

variable "vm_admin_password" {
  type        = string
  description = "The password for the local Administrator account of the virtual machine."
  sensitive   = true
}
