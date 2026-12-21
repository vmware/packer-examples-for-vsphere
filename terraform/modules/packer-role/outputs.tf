# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# OUTPUTS
##################################################################################

output "id" {
  description = "The ID of the role."
  value       = vsphere_role.role.id
}

output "name" {
  description = "The name of the role."
  value       = vsphere_role.role.name
}

output "privileges" {
  description = "The privileges of the role, sorted, without the System privileges that every role has."
  value       = local.privileges
}
