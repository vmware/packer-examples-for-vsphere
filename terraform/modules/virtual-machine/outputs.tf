# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# OUTPUTS
##################################################################################

output "name" {
  description = "The name of the virtual machine."
  value       = vsphere_virtual_machine.vm.name
}

output "moid" {
  description = "The managed object ID of the virtual machine."
  value       = vsphere_virtual_machine.vm.moid
}

output "uuid" {
  description = "The UUID of the virtual machine."
  value       = vsphere_virtual_machine.vm.uuid
}

output "default_ip_address" {
  description = "The IP address that VMware Tools reports for the virtual machine."
  value       = vsphere_virtual_machine.vm.default_ip_address
}

output "guest_ip_addresses" {
  description = "Every IP address that VMware Tools reports for the virtual machine."
  value       = vsphere_virtual_machine.vm.guest_ip_addresses
}

output "power_state" {
  description = "The power state of the virtual machine."
  value       = vsphere_virtual_machine.vm.power_state
}
