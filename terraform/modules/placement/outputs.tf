# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# OUTPUTS
##################################################################################

output "datacenter_id" {
  description = "The managed object ID of the datacenter."
  value       = data.vsphere_datacenter.datacenter.id
}

output "resource_pool_id" {
  description = "The managed object ID of the resource pool: resource_pool if set, otherwise the root resource pool of the cluster."
  value       = var.resource_pool != null ? data.vsphere_resource_pool.pool[0].id : data.vsphere_compute_cluster.cluster[0].resource_pool_id
}

output "datastore_id" {
  description = "The managed object ID of the datastore, or null with a datastore cluster."
  value       = one(data.vsphere_datastore.datastore[*].id)
}

output "datastore_cluster_id" {
  description = "The managed object ID of the datastore cluster, or null with a datastore."
  value       = one(data.vsphere_datastore_cluster.datastore_cluster[*].id)
}

output "network_ids" {
  description = "The managed object IDs of the networks, in the order of the networks input."
  value       = [for network in var.networks : data.vsphere_network.network[network].id]
}

output "folder" {
  description = "The folder path, relative to the virtual machine folder of the datacenter, for the folder input of the virtual-machine module."
  value       = var.folder != null ? trimprefix(data.vsphere_folder.folder[0].path, "/${var.datacenter}/vm/") : null
}

output "tag_ids" {
  description = "The IDs of the tags, in the order of the tags input."
  value       = [for tag in var.tags : data.vsphere_tag.tag["${tag.category}/${tag.name}"].id]
}
