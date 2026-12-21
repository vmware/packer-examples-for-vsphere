# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# VARIABLES
##################################################################################

variable "datacenter" {
  type        = string
  description = "The name of the datacenter."
}

variable "cluster" {
  type        = string
  description = "The name of the cluster. The virtual machine goes in the root resource pool of the cluster, unless resource_pool is set."
  default     = null
}

variable "resource_pool" {
  type        = string
  description = "The name or path of a resource pool, such as cl01/Resources/workloads. Set this, cluster, or both."
  default     = null
  validation {
    condition     = var.cluster != null || var.resource_pool != null
    error_message = "Set cluster, resource_pool, or both."
  }
}

variable "datastore" {
  type        = string
  description = "The name of the datastore. Set this or datastore_cluster."
  default     = null
}

variable "datastore_cluster" {
  type        = string
  description = "The name of the datastore cluster, for placement by Storage DRS. Set this or datastore."
  default     = null
  validation {
    condition     = (var.datastore == null) != (var.datastore_cluster == null)
    error_message = "Set either datastore or datastore_cluster."
  }
}

variable "networks" {
  type        = list(string)
  description = "The names of the networks (port groups or segments), in the order of the network adapters."
  validation {
    condition     = length(var.networks) >= 1
    error_message = "Set at least one network."
  }
}

variable "folder" {
  type        = string
  description = "The path of a virtual machine folder, relative to the virtual machine folder of the datacenter, such as workloads/linux. The folder must exist. Leave it null for the root folder."
  default     = null
  validation {
    condition     = var.folder == null || try(!startswith(var.folder, "/") && !endswith(var.folder, "/"), false)
    error_message = "The folder is a relative path, such as workloads/linux, without a leading or trailing slash."
  }
}

variable "tags" {
  type = list(object({
    category = string
    name     = string
  }))
  description = "The vSphere tags to look up, by category and name."
  default     = []
}
