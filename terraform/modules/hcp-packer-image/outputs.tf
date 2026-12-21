# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# OUTPUTS
##################################################################################

output "template" {
  description = "The name of the virtual machine template that the build made, for the template input of the image module."
  value       = data.hcp_packer_artifact.image.external_identifier
}

output "content_library" {
  description = "The content library and item that the build published to, for the content_library input of the image module (add type), or null when the build didn't publish to a content library."
  value = local.content_library_destination == null ? null : {
    library = split("/", local.content_library_destination)[0]
    item    = split("/", local.content_library_destination)[1]
  }
}

output "version_fingerprint" {
  description = "The version fingerprint of the artifact, which identifies the build."
  value       = data.hcp_packer_artifact.image.version_fingerprint
}

output "labels" {
  description = "The labels of the artifact."
  value       = data.hcp_packer_artifact.image.labels
}
