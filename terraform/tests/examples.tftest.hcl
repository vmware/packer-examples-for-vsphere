# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# Plans each example with the values from its terraform.tfvars.example, with mocked providers, so a
# change to a module that breaks an example fails here. Run from this directory with: terraform test

mock_provider "vsphere" {
  mock_data "vsphere_virtual_machine" {
    defaults = {
      id                      = "vm-100"
      guest_id                = "ubuntu64Guest"
      firmware                = "efi"
      efi_secure_boot_enabled = true
      vtpm                    = false
      scsi_type               = "pvscsi"
      network_interface_types = ["vmxnet3"]
      disks                   = [{ label = "Hard disk 1", size = 40, thin_provisioned = true, eagerly_scrub = false, unit_number = 0 }]
    }
  }
  mock_data "vsphere_folder" {
    defaults = {
      path = "/sfo-w01-dc01/vm/workloads"
    }
  }
  mock_data "vsphere_content_library_item" {
    defaults = {
      id = "item-1"
    }
  }
}

mock_provider "hcp" {
  mock_data "hcp_packer_artifact" {
    defaults = {
      external_identifier = "linux-ubuntu-26.04-lts"
      labels = {
        content_library_destination = "sfo-w01-lib01/linux-ubuntu-26.04-lts"
      }
    }
  }
}

run "content_library_ovf_linux_cloud_init" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/content-library-ovf-linux-cloud-init"
  }

  variables {
    vsphere_server              = "sfo-w01-vc01.example.com"
    vsphere_username            = "svc-terraform-vsphere@example.com"
    vsphere_password            = "************"
    vsphere_insecure            = false
    vsphere_datacenter          = "sfo-w01-dc01"
    vsphere_cluster             = "sfo-w01-cl01"
    vsphere_datastore           = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder              = "workloads"
    vsphere_network             = "w01-172.16.100.0"
    vsphere_content_library     = "sfo-w01-lib01"
    vsphere_content_library_ovf = "linux-ubuntu-26.04-lts"
    vm_name                     = "ubuntu-cloud-init"
    vm_cpus                     = 2
    vm_memory                   = 4096
    vm_disk_size                = 60
    vm_firmware                 = "efi"
    vm_efi_secure_boot_enabled  = true
    vm_network_interface        = "ens33"
    vm_ipv4_address             = "172.16.100.192/24"
    vm_ipv4_gateway             = "172.16.100.1"
    vm_dns_servers              = ["172.16.11.4", "172.16.11.5"]
    vm_dns_search               = ["example.com"]
    vm_username                 = "terraform"
    vm_password_encrypted       = null
    vm_ssh_authorized_keys      = ["<public_key>"]
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "content_library_ovf_linux_cloud_init_hcp_packer" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/content-library-ovf-linux-cloud-init-hcp-packer"
  }

  variables {
    vsphere_server             = "sfo-w01-vc01.example.com"
    vsphere_username           = "svc-terraform-vsphere@example.com"
    vsphere_password           = "************"
    vsphere_insecure           = false
    vsphere_datacenter         = "sfo-w01-dc01"
    vsphere_cluster            = "sfo-w01-cl01"
    vsphere_datastore          = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder             = "workloads"
    vsphere_network            = "w01-172.16.100.0"
    hcp_packer_bucket_name     = "linux-ubuntu-2604-lts"
    hcp_packer_channel         = "stable"
    vm_name                    = "ubuntu-cloud-init"
    vm_cpus                    = 2
    vm_memory                  = 4096
    vm_disk_size               = 60
    vm_firmware                = "efi"
    vm_efi_secure_boot_enabled = true
    vm_network_interface       = "ens33"
    vm_ipv4_address            = "172.16.100.192/24"
    vm_ipv4_gateway            = "172.16.100.1"
    vm_dns_servers             = ["172.16.11.4", "172.16.11.5"]
    vm_dns_search              = ["example.com"]
    vm_username                = "terraform"
    vm_password_encrypted      = null
    vm_ssh_authorized_keys     = ["<public_key>"]
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "content_library_ovf_linux_guest_customization" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/content-library-ovf-linux-guest-customization"
  }

  variables {
    vsphere_server              = "sfo-w01-vc01.example.com"
    vsphere_username            = "svc-terraform-vsphere@example.com"
    vsphere_password            = "************"
    vsphere_insecure            = false
    vsphere_datacenter          = "sfo-w01-dc01"
    vsphere_cluster             = "sfo-w01-cl01"
    vsphere_datastore           = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder              = "workloads"
    vsphere_network             = "w01-172.16.100.0"
    vsphere_content_library     = "sfo-w01-lib01"
    vsphere_content_library_ovf = "linux-ubuntu-26.04-lts"
    vm_name                     = "ubuntu"
    vm_cpus                     = 2
    vm_memory                   = 4096
    vm_disk_size                = 60
    vm_firmware                 = "efi"
    vm_efi_secure_boot_enabled  = true
    vm_hostname                 = "ubuntu"
    vm_domain                   = "example.com"
    vm_ipv4_address             = "172.16.100.10"
    vm_ipv4_netmask             = 24
    vm_ipv4_gateway             = "172.16.100.1"
    vm_dns_suffix_list          = ["example.com"]
    vm_dns_server_list          = ["172.16.11.4", "172.16.11.5"]
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "content_library_ovf_linux_guest_customization_hcp_packer" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/content-library-ovf-linux-guest-customization-hcp-packer"
  }

  variables {
    vsphere_server             = "sfo-w01-vc01.example.com"
    vsphere_username           = "svc-terraform-vsphere@example.com"
    vsphere_password           = "************"
    vsphere_insecure           = false
    vsphere_datacenter         = "sfo-w01-dc01"
    vsphere_cluster            = "sfo-w01-cl01"
    vsphere_datastore          = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder             = "workloads"
    vsphere_network            = "w01-172.16.100.0"
    hcp_packer_bucket_name     = "linux-ubuntu-2604-lts"
    hcp_packer_channel         = "stable"
    vm_name                    = "ubuntu"
    vm_cpus                    = 2
    vm_memory                  = 4096
    vm_disk_size               = 60
    vm_firmware                = "efi"
    vm_efi_secure_boot_enabled = true
    vm_hostname                = "ubuntu"
    vm_domain                  = "example.com"
    vm_ipv4_address            = "172.16.100.10"
    vm_ipv4_netmask            = 24
    vm_ipv4_gateway            = "172.16.100.1"
    vm_dns_suffix_list         = ["example.com"]
    vm_dns_server_list         = ["172.16.11.4", "172.16.11.5"]
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "content_library_ovf_windows_guest_customization" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/content-library-ovf-windows-guest-customization"
  }

  variables {
    vsphere_server              = "sfo-w01-vc01.example.com"
    vsphere_username            = "svc-terraform-vsphere@example.com"
    vsphere_password            = "************"
    vsphere_insecure            = false
    vsphere_datacenter          = "sfo-w01-dc01"
    vsphere_cluster             = "sfo-w01-cl01"
    vsphere_datastore           = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder              = "workloads"
    vsphere_network             = "w01-172.16.100.0"
    vsphere_content_library     = "sfo-w01-lib01"
    vsphere_content_library_ovf = "windows-server-2025-standard-dexp"
    vm_name                     = "windows-server"
    vm_cpus                     = 2
    vm_memory                   = 4096
    vm_disk_size                = 100
    vm_firmware                 = "efi"
    vm_efi_secure_boot_enabled  = true
    vm_ipv4_address             = "172.16.100.192"
    vm_ipv4_netmask             = 24
    vm_ipv4_gateway             = "172.16.100.1"
    vm_dns_suffix_list          = ["example.com"]
    vm_dns_server_list          = ["172.16.11.4", "172.16.11.5"]
    domain                      = "example.com"
    domain_admin_username       = "svc-domain-join@example.com"
    domain_admin_password       = "VMware1!"
    vm_admin_password           = "VMware1!"
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "content_library_ovf_windows_guest_customization_hcp_packer" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/content-library-ovf-windows-guest-customization-hcp-packer"
  }

  variables {
    vsphere_server             = "sfo-w01-vc01.example.com"
    vsphere_username           = "svc-terraform-vsphere@example.com"
    vsphere_password           = "************"
    vsphere_insecure           = false
    vsphere_datacenter         = "sfo-w01-dc01"
    vsphere_cluster            = "sfo-w01-cl01"
    vsphere_datastore          = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder             = "workloads"
    vsphere_network            = "w01-172.16.100.0"
    hcp_packer_bucket_name     = "windows-server-2025"
    hcp_packer_channel         = "stable"
    hcp_packer_component_type  = "vsphere-iso.windows-server-standard-dexp"
    vm_name                    = "windows-server"
    vm_cpus                    = 2
    vm_memory                  = 4096
    vm_disk_size               = 100
    vm_firmware                = "efi"
    vm_efi_secure_boot_enabled = true
    vm_ipv4_address            = "172.16.100.192"
    vm_ipv4_netmask            = 24
    vm_ipv4_gateway            = "172.16.100.1"
    vm_dns_suffix_list         = ["example.com"]
    vm_dns_server_list         = ["172.16.11.4", "172.16.11.5"]
    domain                     = "example.com"
    domain_admin_username      = "svc-domain-join@example.com"
    domain_admin_password      = "VMware1!"
    vm_admin_password          = "VMware1!"
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "content_library_template_linux_guest_customization_hcp_packer" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/content-library-template-linux-guest-customization-hcp-packer"
  }

  variables {
    vsphere_server             = "sfo-w01-vc01.example.com"
    vsphere_username           = "svc-terraform-vsphere@example.com"
    vsphere_password           = "************"
    vsphere_insecure           = false
    vsphere_datacenter         = "sfo-w01-dc01"
    vsphere_cluster            = "sfo-w01-cl01"
    vsphere_datastore          = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder             = "workloads"
    vsphere_network            = "w01-172.16.100.0"
    hcp_packer_bucket_name     = "linux-ubuntu-2604-lts"
    hcp_packer_channel         = "stable"
    vm_name                    = "ubuntu"
    vm_cpus                    = 2
    vm_memory                  = 4096
    vm_disk_size               = 60
    vm_firmware                = "efi"
    vm_efi_secure_boot_enabled = true
    vm_hostname                = "ubuntu"
    vm_domain                  = "example.com"
    vm_ipv4_address            = "172.16.100.10"
    vm_ipv4_netmask            = 24
    vm_ipv4_gateway            = "172.16.100.1"
    vm_dns_suffix_list         = ["example.com"]
    vm_dns_server_list         = ["172.16.11.4", "172.16.11.5"]
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "content_library_template_windows_guest_customization_hcp_packer" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/content-library-template-windows-guest-customization-hcp-packer"
  }

  variables {
    vsphere_server             = "sfo-w01-vc01.example.com"
    vsphere_username           = "svc-terraform-vsphere@example.com"
    vsphere_password           = "************"
    vsphere_insecure           = false
    vsphere_datacenter         = "sfo-w01-dc01"
    vsphere_cluster            = "sfo-w01-cl01"
    vsphere_datastore          = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder             = "workloads"
    vsphere_network            = "w01-172.16.100.0"
    hcp_packer_bucket_name     = "windows-server-2025"
    hcp_packer_channel         = "stable"
    hcp_packer_component_type  = "vsphere-iso.windows-server-standard-dexp"
    vm_name                    = "windows-server"
    vm_cpus                    = 2
    vm_memory                  = 4096
    vm_disk_size               = 100
    vm_firmware                = "efi"
    vm_efi_secure_boot_enabled = true
    vm_ipv4_address            = "172.16.100.192"
    vm_ipv4_netmask            = 24
    vm_ipv4_gateway            = "172.16.100.1"
    vm_dns_suffix_list         = ["example.com"]
    vm_dns_server_list         = ["172.16.11.4", "172.16.11.5"]
    domain                     = "example.com"
    domain_admin_username      = "svc-domain-join@example.com"
    domain_admin_password      = "VMware1!"
    vm_admin_password          = "VMware1!"
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "template_linux_cloud_init" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/template-linux-cloud-init"
  }

  variables {
    vsphere_server             = "sfo-w01-vc01.example.com"
    vsphere_username           = "svc-terraform-vsphere@example.com"
    vsphere_password           = "************"
    vsphere_insecure           = false
    vsphere_datacenter         = "sfo-w01-dc01"
    vsphere_cluster            = "sfo-w01-cl01"
    vsphere_datastore          = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder             = "workloads"
    vsphere_network            = "w01-172.16.100.0"
    vsphere_template           = "linux-ubuntu-26.04-lts"
    vm_name                    = "ubuntu-cloud-init"
    vm_cpus                    = 2
    vm_memory                  = 4096
    vm_firmware                = "efi"
    vm_efi_secure_boot_enabled = true
    vm_network_interface       = "ens33"
    vm_ipv4_address            = "172.16.100.192/24"
    vm_ipv4_gateway            = "172.16.100.1"
    vm_dns_servers             = ["172.16.11.4", "172.16.11.5"]
    vm_dns_search              = ["example.com"]
    vm_username                = "terraform"
    vm_password_encrypted      = null
    vm_ssh_authorized_keys     = ["<public_key>"]
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "template_linux_cloud_init_hcp_packer" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/template-linux-cloud-init-hcp-packer"
  }

  variables {
    vsphere_server             = "sfo-w01-vc01.example.com"
    vsphere_username           = "svc-terraform-vsphere@example.com"
    vsphere_password           = "************"
    vsphere_insecure           = false
    vsphere_datacenter         = "sfo-w01-dc01"
    vsphere_cluster            = "sfo-w01-cl01"
    vsphere_datastore          = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder             = "workloads"
    vsphere_network            = "w01-172.16.100.0"
    hcp_packer_bucket_name     = "linux-ubuntu-2604-lts"
    hcp_packer_channel         = "stable"
    vm_name                    = "ubuntu-cloud-init"
    vm_cpus                    = 2
    vm_memory                  = 4096
    vm_firmware                = "efi"
    vm_efi_secure_boot_enabled = true
    vm_network_interface       = "ens33"
    vm_ipv4_address            = "172.16.100.192/24"
    vm_ipv4_gateway            = "172.16.100.1"
    vm_dns_servers             = ["172.16.11.4", "172.16.11.5"]
    vm_dns_search              = ["example.com"]
    vm_username                = "terraform"
    vm_password_encrypted      = null
    vm_ssh_authorized_keys     = ["<public_key>"]
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "template_linux_guest_customization" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/template-linux-guest-customization"
  }

  variables {
    vsphere_server             = "sfo-w01-vc01.example.com"
    vsphere_username           = "svc-terraform-vsphere@example.com"
    vsphere_password           = "************"
    vsphere_insecure           = false
    vsphere_datacenter         = "sfo-w01-dc01"
    vsphere_cluster            = "sfo-w01-cl01"
    vsphere_datastore          = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder             = "workloads"
    vsphere_network            = "w01-172.16.100.0"
    vsphere_template           = "linux-ubuntu-26.04-lts"
    vm_name                    = "ubuntu"
    vm_cpus                    = 2
    vm_memory                  = 4096
    vm_firmware                = "efi"
    vm_efi_secure_boot_enabled = true
    vm_hostname                = "ubuntu"
    vm_domain                  = "example.com"
    vm_ipv4_address            = "172.16.100.10"
    vm_ipv4_netmask            = 24
    vm_ipv4_gateway            = "172.16.100.1"
    vm_dns_suffix_list         = ["example.com"]
    vm_dns_server_list         = ["172.16.11.4", "172.16.11.5"]
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "template_linux_guest_customization_hcp_packer" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/template-linux-guest-customization-hcp-packer"
  }

  variables {
    vsphere_server             = "sfo-w01-vc01.example.com"
    vsphere_username           = "svc-terraform-vsphere@example.com"
    vsphere_password           = "************"
    vsphere_insecure           = false
    vsphere_datacenter         = "sfo-w01-dc01"
    vsphere_cluster            = "sfo-w01-cl01"
    vsphere_datastore          = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder             = "workloads"
    vsphere_network            = "w01-172.16.100.0"
    hcp_packer_bucket_name     = "linux-ubuntu-2604-lts"
    hcp_packer_channel         = "stable"
    vm_name                    = "ubuntu"
    vm_cpus                    = 2
    vm_memory                  = 4096
    vm_disk_size               = 60
    vm_firmware                = "efi"
    vm_efi_secure_boot_enabled = true
    vm_hostname                = "ubuntu"
    vm_domain                  = "example.com"
    vm_ipv4_address            = "172.16.100.10"
    vm_ipv4_netmask            = 24
    vm_ipv4_gateway            = "172.16.100.1"
    vm_dns_suffix_list         = ["example.com"]
    vm_dns_server_list         = ["172.16.11.4", "172.16.11.5"]
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "template_windows_guest_customization" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/template-windows-guest-customization"
  }

  variables {
    vsphere_server             = "sfo-w01-vc01.example.com"
    vsphere_username           = "svc-terraform-vsphere@example.com"
    vsphere_password           = "************"
    vsphere_insecure           = false
    vsphere_datacenter         = "sfo-w01-dc01"
    vsphere_cluster            = "sfo-w01-cl01"
    vsphere_datastore          = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder             = "workloads"
    vsphere_network            = "w01-172.16.100.0"
    vsphere_template           = "windows-server-2025-standard-dexp"
    vm_name                    = "windows-server"
    vm_cpus                    = 2
    vm_memory                  = 4096
    vm_firmware                = "efi"
    vm_efi_secure_boot_enabled = true
    vm_ipv4_address            = "172.16.100.10"
    vm_ipv4_netmask            = 24
    vm_ipv4_gateway            = "172.16.100.1"
    vm_dns_suffix_list         = ["example.com"]
    vm_dns_server_list         = ["172.16.11.4", "172.16.11.5"]
    domain                     = "example.com"
    domain_admin_username      = "svc-domain-join@example.com"
    domain_admin_password      = "VMware1!"
    vm_admin_password          = "VMware1!"
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "template_windows_guest_customization_hcp_packer" {
  command = plan

  module {
    source = "../vsphere-virtual-machine/template-windows-guest-customization-hcp-packer"
  }

  variables {
    vsphere_server             = "sfo-w01-vc01.example.com"
    vsphere_username           = "svc-terraform-vsphere@example.com"
    vsphere_password           = "************"
    vsphere_insecure           = false
    vsphere_datacenter         = "sfo-w01-dc01"
    vsphere_cluster            = "sfo-w01-cl01"
    vsphere_datastore          = "sfo-w01-cl01-ds-vsan01"
    vsphere_folder             = "workloads"
    vsphere_network            = "w01-172.16.100.0"
    hcp_packer_bucket_name     = "windows-server-2025"
    hcp_packer_channel         = "stable"
    hcp_packer_component_type  = "vsphere-iso.windows-server-standard-dexp"
    vm_name                    = "windows-server"
    vm_cpus                    = 2
    vm_memory                  = 4096
    vm_firmware                = "efi"
    vm_efi_secure_boot_enabled = true
    vm_ipv4_address            = "172.16.100.10"
    vm_ipv4_netmask            = 24
    vm_ipv4_gateway            = "172.16.100.1"
    vm_dns_suffix_list         = ["example.com"]
    vm_dns_server_list         = ["172.16.11.4", "172.16.11.5"]
    domain                     = "example.com"
    domain_admin_username      = "svc-domain-join@example.com"
    domain_admin_password      = "VMware1!"
    vm_admin_password          = "VMware1!"
  }

  assert {
    condition     = output.vm_name == var.vm_name
    error_message = "The example must plan a virtual machine named vm_name."
  }
}

run "vsphere_role" {
  command = plan

  module {
    source = "../vsphere-role"
  }

  variables {
    vsphere_server                       = "sfo-m01-vc01.example.com"
    vsphere_username                     = "svc-terraform-vsphere@example.com"
    vsphere_password                     = "************"
    vsphere_insecure                     = false
    packer_vsphere_role                  = "Packer to vSphere Integration"
    packer_vsphere_additional_privileges = []
  }

  assert {
    condition     = output.role_name == var.packer_vsphere_role
    error_message = "The example must plan a role named packer_vsphere_role."
  }
  assert {
    condition     = length(output.role_privileges) == 33
    error_message = "The role must have the privileges that the builds need."
  }
}
