# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# The outputs for an artifact with and without a content library label, with a mocked HCP provider. Run with: terraform test

mock_provider "hcp" {
  alias = "library"
  mock_data "hcp_packer_artifact" {
    defaults = {
      external_identifier = "linux-ubuntu-24.04-lts-v0.22.1"
      version_fingerprint = "abc123"
      labels = {
        content_library_destination = "lib01/linux-ubuntu-24.04-lts"
      }
    }
  }
}

mock_provider "hcp" {
  mock_data "hcp_packer_artifact" {
    defaults = {
      external_identifier = "linux-ubuntu-24.04-lts-v0.22.1"
      labels              = {}
    }
  }
}

variables {
  bucket_name  = "linux-ubuntu-24-04-lts"
  channel_name = "latest"
  region       = "dc01"
}

run "content_library_destination" {
  command = plan
  providers = {
    hcp = hcp.library
  }

  assert {
    condition     = output.content_library == { library = "lib01", item = "linux-ubuntu-24.04-lts" }
    error_message = "The content library and item must come from the content_library_destination label."
  }
  assert {
    condition     = output.template == "linux-ubuntu-24.04-lts-v0.22.1"
    error_message = "The template must be the external identifier."
  }
}

run "template_only" {
  command = plan

  assert {
    condition     = output.content_library == null
    error_message = "Without the label, content_library must be null."
  }
}
