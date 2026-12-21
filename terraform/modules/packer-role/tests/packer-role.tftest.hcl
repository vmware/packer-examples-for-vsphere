# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# The privileges and the input validations, with a mocked vSphere provider. Run with: terraform test

mock_provider "vsphere" {}

run "defaults" {
  command = plan

  assert {
    condition     = output.name == "Packer to vSphere Integration"
    error_message = "The default name must be Packer to vSphere Integration."
  }
  assert {
    condition     = length(output.privileges) == 33
    error_message = "The role must have the 33 privileges that the builds need."
  }
  assert {
    condition     = jsonencode(output.privileges) == jsonencode(sort(output.privileges))
    error_message = "The privileges must be sorted."
  }
  assert {
    condition     = !contains(output.privileges, "System.Read") && contains(output.privileges, "VirtualMachine.Interact.PutUsbScanCodes")
    error_message = "The role must have the build privileges and leave out the System privileges."
  }
}

run "additional_privileges" {
  command = plan

  variables {
    additional_privileges = ["Cryptographer.EncryptNew", "VirtualMachine.Config.AddNewDisk"]
  }

  assert {
    condition     = length(output.privileges) == 34 && contains(output.privileges, "Cryptographer.EncryptNew")
    error_message = "An additional privilege must be added once, and a duplicate must be ignored."
  }
}

run "replace_privileges" {
  command = plan

  variables {
    privileges = ["Datastore.Browse", "System.Read"]
  }

  assert {
    condition     = jsonencode(output.privileges) == jsonencode(["Datastore.Browse"])
    error_message = "The privileges must replace the build privileges, without the System privileges."
  }
}


run "invalid_privilege" {
  command = plan

  variables {
    additional_privileges = ["Add library item"]
  }

  expect_failures = [var.additional_privileges]
}
