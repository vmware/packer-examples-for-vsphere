# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# The placement IDs and the input validations, with a mocked vSphere provider. Run with: terraform test

mock_provider "vsphere" {
  mock_data "vsphere_compute_cluster" {
    defaults = {
      resource_pool_id = "resgroup-8"
    }
  }
  mock_data "vsphere_resource_pool" {
    defaults = {
      id = "resgroup-20"
    }
  }
  mock_data "vsphere_folder" {
    defaults = {
      path = "/dc01/vm/workloads/linux"
    }
  }
}

run "cluster_and_datastore" {
  command = plan

  variables {
    datacenter = "dc01"
    cluster    = "cl01"
    datastore  = "ds01"
    networks   = ["pg-app", "pg-backup"]
    folder     = "workloads/linux"
  }

  assert {
    condition     = output.resource_pool_id == "resgroup-8"
    error_message = "Without resource_pool, the pool must be the root pool of the cluster."
  }
  assert {
    condition     = output.datastore_id != null && output.datastore_cluster_id == null
    error_message = "With a datastore, only datastore_id may be set."
  }
  assert {
    condition     = length(output.network_ids) == 2
    error_message = "There must be one network ID for each network."
  }
  assert {
    condition     = output.folder == "workloads/linux"
    error_message = "The folder must be relative to the virtual machine folder of the datacenter."
  }
}

run "resource_pool_and_datastore_cluster" {
  command = plan

  variables {
    datacenter        = "dc01"
    resource_pool     = "cl01/Resources/workloads"
    datastore_cluster = "dsc01"
    networks          = ["pg-app"]
    tags              = [{ category = "environment", name = "production" }]
  }

  assert {
    condition     = output.resource_pool_id == "resgroup-20"
    error_message = "With resource_pool, the pool must be that pool."
  }
  assert {
    condition     = output.datastore_id == null && output.datastore_cluster_id != null
    error_message = "With a datastore cluster, only datastore_cluster_id may be set."
  }
  assert {
    condition     = length(output.tag_ids) == 1 && output.folder == null
    error_message = "There must be one tag ID, and no folder."
  }
}

run "no_compute_fails" {
  command = plan
  variables {
    datacenter = "dc01"
    datastore  = "ds01"
    networks   = ["pg-app"]
  }
  expect_failures = [var.resource_pool]
}

run "two_datastores_fail" {
  command = plan
  variables {
    datacenter        = "dc01"
    cluster           = "cl01"
    datastore         = "ds01"
    datastore_cluster = "dsc01"
    networks          = ["pg-app"]
  }
  expect_failures = [var.datastore_cluster]
}

run "absolute_folder_fails" {
  command = plan
  variables {
    datacenter = "dc01"
    cluster    = "cl01"
    datastore  = "ds01"
    networks   = ["pg-app"]
    folder     = "/dc01/vm/workloads"
  }
  expect_failures = [var.folder]
}
