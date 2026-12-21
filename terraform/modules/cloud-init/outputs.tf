# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# OUTPUTS
##################################################################################

output "metadata" {
  description = "The instance metadata and network configuration, as YAML."
  value       = local.metadata
}

output "userdata" {
  description = "The cloud-config user data."
  value       = local.userdata
  sensitive   = true
}

output "extra_config" {
  description = "The guestinfo settings for the VMware datasource, for the extra_config input of the virtual-machine module."
  value = {
    "guestinfo.metadata"          = base64encode(local.metadata)
    "guestinfo.metadata.encoding" = "base64"
    "guestinfo.userdata"          = base64encode(local.userdata)
    "guestinfo.userdata.encoding" = "base64"
  }
  sensitive = true
}
