# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# LOCALS
##################################################################################

locals {
  # The privileges that the builds need, on top of the privileges of the Read-Only role. Keep in step with
  # docs/getting-started/privileges.md.
  build_privileges = [
    "ContentLibrary.AddLibraryItem",
    "ContentLibrary.UpdateLibraryItem",
    "Cryptographer.Access",
    "Cryptographer.Encrypt",
    "Datastore.AllocateSpace",
    "Datastore.Browse",
    "Datastore.FileManagement",
    "Host.Config.SystemManagement",
    "Network.Assign",
    "Resource.AssignVMToPool",
    "VApp.Export",
    "VirtualMachine.Config.AddNewDisk",
    "VirtualMachine.Config.AddRemoveDevice",
    "VirtualMachine.Config.AdvancedConfig",
    "VirtualMachine.Config.Annotation",
    "VirtualMachine.Config.CPUCount",
    "VirtualMachine.Config.EditDevice",
    "VirtualMachine.Config.Memory",
    "VirtualMachine.Config.Resource",
    "VirtualMachine.Config.Settings",
    "VirtualMachine.Interact.DeviceConnection",
    "VirtualMachine.Interact.PowerOff",
    "VirtualMachine.Interact.PowerOn",
    "VirtualMachine.Interact.PutUsbScanCodes",
    "VirtualMachine.Interact.SetCDMedia",
    "VirtualMachine.Interact.SetFloppyMedia",
    "VirtualMachine.Inventory.Create",
    "VirtualMachine.Inventory.CreateFromExisting",
    "VirtualMachine.Inventory.Delete",
    "VirtualMachine.Provisioning.CreateTemplateFromVM",
    "VirtualMachine.Provisioning.MarkAsTemplate",
    "VirtualMachine.Provisioning.MarkAsVM",
    "VirtualMachine.State.CreateSnapshot",
  ]

  # Sorted and without duplicates, as vCenter Server returns them, so the plan has no changes after an apply.
  # vCenter Server gives every role the System.Anonymous, System.Read, and System.View privileges, and doesn't
  # list them, so they're left out.
  privileges = sort(distinct([
    for p in concat(coalesce(var.privileges, local.build_privileges), var.additional_privileges) : p
    if !contains(["System.Anonymous", "System.Read", "System.View"], p)
  ]))
}

##################################################################################
# RESOURCES
##################################################################################

resource "vsphere_role" "role" {
  name            = var.name
  role_privileges = local.privileges
}
