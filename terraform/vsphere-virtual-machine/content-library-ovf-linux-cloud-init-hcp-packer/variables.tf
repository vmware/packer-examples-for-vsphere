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

# Guest Settings (cloud-init)

variable "vm_network_interface" {
  type        = string
  description = "The name of the network interface in the guest operating system: ens33 for most templates, and eth0 for VMware Photon OS and SUSE Linux Enterprise Server 15."
  default     = "ens33"
  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]{1,15}$", var.vm_network_interface))
    error_message = "The vm_network_interface must be an interface name, such as ens33 or eth0."
  }
}

variable "vm_ipv4_address" {
  type        = string
  description = "The IPv4 address of the virtual machine with its prefix length, such as 172.16.100.192/24. Leave it null for DHCP."
  default     = null
  validation {
    condition     = var.vm_ipv4_address == null || can(regex("^(\\d{1,3}\\.){3}\\d{1,3}/\\d{1,2}$", var.vm_ipv4_address)) && can(cidrhost(var.vm_ipv4_address, 0))
    error_message = "The vm_ipv4_address must be an IPv4 address with a prefix length, such as 172.16.100.192/24, or null for DHCP."
  }
}

variable "vm_ipv4_gateway" {
  type        = string
  description = "The IPv4 default gateway. Required with vm_ipv4_address; leave it null for DHCP."
  default     = null
  validation {
    condition     = var.vm_ipv4_address == null ? var.vm_ipv4_gateway == null : can(regex("^(\\d{1,3}\\.){3}\\d{1,3}$", var.vm_ipv4_gateway)) && can(cidrhost("${var.vm_ipv4_gateway}/32", 0))
    error_message = "The vm_ipv4_gateway must be an IPv4 address, such as 172.16.100.1, with vm_ipv4_address, and null with DHCP."
  }
}

variable "vm_dns_servers" {
  type        = list(string)
  description = "The IPv4 addresses of the DNS servers. With DHCP, leave it empty to use the DNS servers from the DHCP server."
  default     = []
  validation {
    condition     = alltrue([for server in var.vm_dns_servers : can(regex("^(\\d{1,3}\\.){3}\\d{1,3}$", server)) && can(cidrhost("${server}/32", 0))])
    error_message = "Each of the vm_dns_servers must be an IPv4 address, such as 172.16.11.4."
  }
}

variable "vm_dns_search" {
  type        = list(string)
  description = "The DNS search domains, used with vm_dns_servers."
  default     = []
}

variable "vm_username" {
  type        = string
  description = "The name of the user that cloud-init creates, with passwordless sudo."
  default     = "terraform"
  validation {
    condition     = can(regex("^[a-z_][a-z0-9_-]{0,31}$", var.vm_username))
    error_message = "The vm_username must start with a lowercase letter or an underscore, and have only lowercase letters, digits, underscores, and hyphens (up to 32)."
  }
}

variable "vm_password_encrypted" {
  type        = string
  description = "The encrypted password of the user, such as the output of 'mkpasswd -m sha-512'. Leave it null to lock the password and sign in with an SSH key."
  default     = null
  sensitive   = true
  validation {
    condition     = var.vm_password_encrypted == null || can(regex("^\\$[0-9a-z]+\\$", var.vm_password_encrypted))
    error_message = "The vm_password_encrypted must be an encrypted password, such as the output of 'mkpasswd -m sha-512', not a plaintext password."
  }
}

variable "vm_ssh_authorized_keys" {
  type        = list(string)
  description = "The SSH public keys of the user."
  default     = []
  validation {
    condition     = length(var.vm_ssh_authorized_keys) > 0 || var.vm_password_encrypted != null
    error_message = "Set vm_ssh_authorized_keys, vm_password_encrypted, or both, so that the user can sign in."
  }
}
