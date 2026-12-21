# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# DATA SOURCES
##################################################################################

data "vsphere_datacenter" "datacenter" {
  name = var.datacenter
}

data "vsphere_compute_cluster" "cluster" {
  count         = var.cluster != null ? 1 : 0
  name          = var.cluster
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

data "vsphere_resource_pool" "pool" {
  count         = var.resource_pool != null ? 1 : 0
  name          = var.resource_pool
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

data "vsphere_datastore" "datastore" {
  count         = var.datastore != null ? 1 : 0
  name          = var.datastore
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

data "vsphere_datastore_cluster" "datastore_cluster" {
  count         = var.datastore_cluster != null ? 1 : 0
  name          = var.datastore_cluster
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

data "vsphere_network" "network" {
  for_each      = toset(var.networks)
  name          = each.value
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

# Checks that the folder exists, so a typo fails in the plan and not halfway through the apply.
data "vsphere_folder" "folder" {
  count = var.folder != null ? 1 : 0
  path  = "/${var.datacenter}/vm/${var.folder}"
}

data "vsphere_tag_category" "category" {
  for_each = toset([for tag in var.tags : tag.category])
  name     = each.value
}

data "vsphere_tag" "tag" {
  for_each    = { for tag in var.tags : "${tag.category}/${tag.name}" => tag }
  name        = each.value.name
  category_id = data.vsphere_tag_category.category[each.value.category].id
}
