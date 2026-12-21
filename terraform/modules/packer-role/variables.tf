# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# VARIABLES
##################################################################################

variable "name" {
  type        = string
  description = "The name of the role."
  default     = "Packer to vSphere Integration"
  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "The name must not be empty."
  }
}

variable "privileges" {
  type        = list(string)
  description = "The privileges of the role, which replace the privileges that the builds need. Leave it null to use the privileges that the builds need."
  default     = null
  validation {
    condition     = var.privileges == null || alltrue([for p in coalesce(var.privileges, []) : can(regex("^[A-Za-z][A-Za-z0-9]*(\\.[A-Za-z0-9]+)+$", p))])
    error_message = "Each privilege must be a privilege ID, such as VirtualMachine.Config.AddNewDisk."
  }
}

variable "additional_privileges" {
  type        = list(string)
  description = "Privileges to add to the privileges of the role, such as Cryptographer.EncryptNew for encrypted builds."
  default     = []
  validation {
    condition     = alltrue([for p in var.additional_privileges : can(regex("^[A-Za-z][A-Za-z0-9]*(\\.[A-Za-z0-9]+)+$", p))])
    error_message = "Each privilege must be a privilege ID, such as VirtualMachine.Config.AddNewDisk."
  }
}
