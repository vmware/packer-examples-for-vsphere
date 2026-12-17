# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# OUTPUTS
##################################################################################

output "vm_name" {
  description = "The name of the virtual machine."
  value       = vsphere_virtual_machine.vm.name
}

output "vm_ip_address" {
  description = "The IP address that VMware Tools reports for the virtual machine."
  value       = vsphere_virtual_machine.vm.default_ip_address
}

output "vm_moid" {
  description = "The managed object ID of the virtual machine."
  value       = vsphere_virtual_machine.vm.moid
}

output "vm_uuid" {
  description = "The UUID of the virtual machine."
  value       = vsphere_virtual_machine.vm.uuid
}
