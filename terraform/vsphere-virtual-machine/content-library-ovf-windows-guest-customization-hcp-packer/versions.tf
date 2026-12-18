# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# VERSIONS
##################################################################################

terraform {
  required_providers {
    hcp = {
      source  = "hashicorp/hcp"
      version = ">= 0.115.0, < 0.116.0"
    }
    vsphere = {
      source  = "vmware/vsphere"
      version = ">= 2.18.0, < 3.0.0"
    }
  }
  required_version = ">= 1.16.0"
}
