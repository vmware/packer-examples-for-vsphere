# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# OUTPUTS
##################################################################################

output "role_id" {
  description = "The ID of the role."
  value       = module.packer_role.id
}

output "role_name" {
  description = "The name of the role."
  value       = module.packer_role.name
}

output "role_privileges" {
  description = "The privileges of the role."
  value       = module.packer_role.privileges
}
