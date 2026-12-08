# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

/*
    DESCRIPTION:
    Red Hat Enterprise Linux 10 network variables.
    Packer Plugin for VMware vSphere: 'vsphere-iso' builder.
*/

// VM Network Settings

variable "vm_network_device" {
  type        = string
  description = "The network device of the virtual machine (e.g. ens192). By default, the first device with a link."
  default     = null
}

variable "vm_ip_address" {
  type        = string
  description = "The IP address of the virtual machine (e.g. 172.16.100.192)."
  default     = null
  validation {
    condition     = var.vm_ip_address == null ? true : can(regex("^((25[0-5]|2[0-4][0-9]|1?[0-9]?[0-9])\\.){3}(25[0-5]|2[0-4][0-9]|1?[0-9]?[0-9])$", var.vm_ip_address))
    error_message = "The vm_ip_address must be an IPv4 address, such as \"172.16.100.192\"."
  }
}

variable "vm_ip_netmask" {
  type        = number
  description = "The netmask of the virtual machine (e.g. 24)."
  default     = null
  validation {
    condition     = var.vm_ip_netmask == null ? true : var.vm_ip_netmask >= 1 && var.vm_ip_netmask <= 32
    error_message = "The vm_ip_netmask must be a prefix length from 1 to 32, such as 24."
  }
}

variable "vm_ip_gateway" {
  type        = string
  description = "The gateway of the virtual machine (e.g. 172.16.100.1)."
  default     = null
  validation {
    condition     = var.vm_ip_gateway == null ? true : can(regex("^((25[0-5]|2[0-4][0-9]|1?[0-9]?[0-9])\\.){3}(25[0-5]|2[0-4][0-9]|1?[0-9]?[0-9])$", var.vm_ip_gateway))
    error_message = "The vm_ip_gateway must be an IPv4 address, such as \"172.16.100.1\"."
  }
}

variable "vm_dns_list" {
  type        = list(string)
  description = "The nameservers of the virtual machine."
  default     = []
  validation {
    condition     = alltrue([for server in var.vm_dns_list : can(regex("^((25[0-5]|2[0-4][0-9]|1?[0-9]?[0-9])\\.){3}(25[0-5]|2[0-4][0-9]|1?[0-9]?[0-9])$", server))])
    error_message = "Each server in vm_dns_list must be an IPv4 address."
  }
}

variable "vm_ip_reset" {
  type        = bool
  description = "Reset a static IP address to DHCP at the end of the build, so that virtual machines deployed from the template don't reuse it."
  default     = true
}
