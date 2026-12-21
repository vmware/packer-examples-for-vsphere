# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# OUTPUTS
##################################################################################

output "image" {
  description = "The image for the image input of the virtual-machine module: its ID and type, and the hardware of a template."
  value       = local.image
}
