# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# OUTPUTS
##################################################################################

output "role_id" {
  description = "The ID of the role."
  value       = vsphere_role.packer_vsphere.id
}

output "role_name" {
  description = "The name of the role."
  value       = vsphere_role.packer_vsphere.name
}
