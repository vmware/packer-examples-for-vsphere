# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# VARIABLES
##################################################################################

variable "datacenter_id" {
  type        = string
  description = "The managed object ID of the datacenter that holds the template, such as the datacenter_id output of the placement module."
}

variable "template" {
  type        = string
  description = "The name or inventory path of a virtual machine template, such as linux-ubuntu-24.04-lts-v0.22.1. Set this or content_library."
  default     = null
}

variable "content_library" {
  type = object({
    library = string
    item    = string
    type    = optional(string, "ovf")
  })
  description = "The content library and the name of the item. type is ovf for an OVF template, or vm-template for a virtual machine template. Set this or template."
  default     = null
  validation {
    condition     = (var.template == null) != (var.content_library == null)
    error_message = "Set either template or content_library."
  }
  validation {
    condition     = var.content_library == null || try(contains(["ovf", "vm-template"], var.content_library.type), false)
    error_message = "The content_library type must be ovf or vm-template."
  }
}
