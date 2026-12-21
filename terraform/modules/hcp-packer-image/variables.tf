# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# VARIABLES
##################################################################################

variable "bucket_name" {
  type        = string
  description = "The name of the HCP Packer bucket, such as linux-ubuntu-24-04-lts."
}

variable "channel_name" {
  type        = string
  description = "The name of the HCP Packer channel, such as latest or production."
}

variable "region" {
  type        = string
  description = "The region of the artifact: the name of the vSphere datacenter that the build published to."
}

variable "component_type" {
  type        = string
  description = "The Packer source that built the artifact, such as vsphere-iso.windows-server-standard-core. Needed when a build publishes several artifacts to the same bucket, as the Windows builds do."
  default     = null
}
