# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# VARIABLES
##################################################################################

# Credentials

variable "vsphere_server" {
  type        = string
  description = "The fully qualified domain name or IP address of the vCenter Server instance. (e.g. sfo-m01-vc01.sfo.example.com)"
  validation {
    condition     = length(trimspace(var.vsphere_server)) > 0 && !can(regex("^[a-z]+://", var.vsphere_server))
    error_message = "The vsphere_server must be the FQDN or IP address of vCenter Server, without https://."
  }
}

variable "vsphere_username" {
  type        = string
  description = "The username to login to the vCenter Server instance. (e.g. administrator@vsphere.local)"
  sensitive   = true
}

variable "vsphere_password" {
  type        = string
  description = "The password for the login to the vCenter Server instance."
  sensitive   = true
}

variable "vsphere_insecure" {
  type        = bool
  description = "Set to true for self-signed certificates."
  default     = false
}

# Role

variable "packer_vsphere_role" {
  type        = string
  description = "The name of the custom role for HashiCorp Packer."
  default     = "Packer to vSphere Integration"
}

variable "packer_vsphere_additional_privileges" {
  type        = list(string)
  description = "Privileges to add to the privileges that the builds need. (e.g. [\"Cryptographer.EncryptNew\"])"
  default     = []
}
