# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# VARIABLES
##################################################################################

# Metadata

variable "hostname" {
  type        = string
  description = "The host name of the guest."
  validation {
    condition     = can(regex("^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$", var.hostname))
    error_message = "The hostname must be 1 to 63 letters, numbers, or hyphens, and can't start or end with a hyphen."
  }
}

variable "instance_id" {
  type        = string
  description = "The cloud-init instance ID. cloud-init runs its per-instance modules again when it changes. Leave it null to use the hostname."
  default     = null
}

variable "ethernets" {
  type = list(object({
    name         = string
    ipv4_address = optional(string)
    ipv4_gateway = optional(string)
    ipv6_address = optional(string)
    ipv6_gateway = optional(string)
    dns_servers  = optional(list(string))
    dns_search   = optional(list(string))
  }))
  description = <<-EOT
    The network interfaces, by their name in the guest: ens33 for most templates, and eth0 for VMware Photon OS and SUSE
    Linux Enterprise Server 15. An interface without an ipv4_address uses DHCP. Addresses use prefix notation, such as
    172.16.100.192/24. dns_servers and dns_search default to the module inputs of the same name.
  EOT
  default     = [{ name = "ens33" }]
  validation {
    condition     = length(var.ethernets) >= 1 && length(distinct([for ethernet in var.ethernets : ethernet.name])) == length(var.ethernets)
    error_message = "Set at least one ethernet, each with a different name."
  }
  validation {
    condition     = alltrue([for ethernet in var.ethernets : can(regex("^[A-Za-z0-9_.-]{1,15}$", ethernet.name))])
    error_message = "Each ethernet name must be an interface name, such as ens33 or eth0."
  }
  validation {
    condition = alltrue([
      for ethernet in var.ethernets :
      (ethernet.ipv4_address == null || can(regex("^(\\d{1,3}\\.){3}\\d{1,3}/\\d{1,2}$", ethernet.ipv4_address)) && can(cidrnetmask(ethernet.ipv4_address))) &&
      (ethernet.ipv6_address == null || strcontains(coalesce(ethernet.ipv6_address, ":"), ":") && can(cidrhost(ethernet.ipv6_address, 0)))
    ])
    error_message = "Each ipv4_address and ipv6_address must have a prefix length, such as 172.16.100.192/24."
  }
  validation {
    condition = alltrue([
      for ethernet in var.ethernets :
      ethernet.ipv4_gateway == null || ethernet.ipv4_address != null && try(cidrhost("${ethernet.ipv4_gateway}/${split("/", ethernet.ipv4_address)[1]}", 0) == cidrhost(ethernet.ipv4_address, 0), false)
    ])
    error_message = "Each ipv4_gateway needs an ipv4_address, and must be in its network."
  }
  validation {
    condition     = length([for ethernet in var.ethernets : ethernet if ethernet.ipv4_gateway != null]) <= 1 && length([for ethernet in var.ethernets : ethernet if ethernet.ipv6_gateway != null]) <= 1
    error_message = "Set the ipv4_gateway and the ipv6_gateway on one ethernet at most: each is the default route."
  }
}

variable "dns_servers" {
  type        = list(string)
  description = "The IP addresses of the DNS servers. With DHCP, leave it empty to use the DNS servers from the DHCP server."
  default     = []
  validation {
    condition     = alltrue([for server in var.dns_servers : can(cidrhost("${server}/${strcontains(server, ":") ? 128 : 32}", 0))])
    error_message = "Each of the dns_servers must be an IP address, such as 172.16.11.4."
  }
}

variable "dns_search" {
  type        = list(string)
  description = "The DNS search domains, used with dns_servers."
  default     = []
}

# User Data

variable "users" {
  type = list(object({
    name                = string
    password_encrypted  = optional(string)
    ssh_authorized_keys = optional(list(string), [])
    sudo                = optional(bool, true)
    groups              = optional(list(string), [])
    primary_group       = optional(string)
    shell               = optional(string, "/bin/bash")
  }))
  description = <<-EOT
    The users that cloud-init creates. password_encrypted is an encrypted password, such as the output of
    'mkpasswd -m sha-512'; leave it null to lock the password and sign in with an SSH key. sudo gives passwordless sudo.
    The distribution's default user is not created.
  EOT
  default     = []
  validation {
    condition     = alltrue([for user in var.users : can(regex("^[a-z_][a-z0-9_-]{0,31}$", user.name))])
    error_message = "Each user name must start with a lowercase letter or an underscore, and have only lowercase letters, digits, underscores, and hyphens (up to 32)."
  }
  validation {
    condition     = length(distinct([for user in var.users : user.name])) == length(var.users)
    error_message = "Each user needs a different name."
  }
  validation {
    condition     = alltrue([for user in var.users : user.password_encrypted == null || can(regex("^\\$[0-9a-z]+\\$", user.password_encrypted))])
    error_message = "Each password_encrypted must be an encrypted password, such as the output of 'mkpasswd -m sha-512', not a plaintext password."
  }
  validation {
    condition     = alltrue([for user in var.users : length(user.ssh_authorized_keys) > 0 || user.password_encrypted != null])
    error_message = "Set ssh_authorized_keys, password_encrypted, or both for each user, so that the user can sign in."
  }
}

variable "cloud_config" {
  type        = any
  description = "More cloud-config modules for the user data, such as packages, runcmd, or write_files. users comes from the users input."
  default     = {}
  validation {
    condition     = can(keys(var.cloud_config)) && !contains(try(keys(var.cloud_config), []), "users")
    error_message = "The cloud_config must be an object, and users goes in the users input."
  }
}
