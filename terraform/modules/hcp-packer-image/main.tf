# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# DATA SOURCES
##################################################################################

data "hcp_packer_artifact" "image" {
  bucket_name    = var.bucket_name
  channel_name   = var.channel_name
  platform       = "vsphere"
  region         = var.region
  component_type = var.component_type
}

##################################################################################
# LOCALS
##################################################################################

locals {
  # The builds label the artifact with the content library and item they published to, as "<library>/<item>".
  content_library_destination = try(data.hcp_packer_artifact.image.labels["content_library_destination"], null)
}
