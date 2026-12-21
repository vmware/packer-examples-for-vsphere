# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# The planned virtual machine and the input validations, with a mocked vSphere provider. Run with: terraform test

mock_provider "vsphere" {}

variables {
  name             = "app01"
  resource_pool_id = "resgroup-1"
  datastore_id     = "datastore-1"
  num_cpus         = 2
  memory           = 4096
  network_interfaces = [
    { network_id = "network-1" },
  ]
  image = {
    id                      = "vm-100"
    type                    = "template"
    guest_id                = "ubuntu64Guest"
    firmware                = "efi"
    efi_secure_boot_enabled = true
    vtpm                    = false
    scsi_type               = "pvscsi"
    network_interface_types = ["vmxnet3"]
    disks                   = [{ size = 40, thin_provisioned = true, eagerly_scrub = false }]
  }
}

run "template_defaults" {
  command = plan

  assert {
    condition     = vsphere_virtual_machine.vm.guest_id == "ubuntu64Guest" && vsphere_virtual_machine.vm.firmware == "efi" && vsphere_virtual_machine.vm.efi_secure_boot_enabled
    error_message = "A template clone must keep the guest ID, firmware, and Secure Boot of the template."
  }
  assert {
    condition     = length(vsphere_virtual_machine.vm.disk) == 1 && vsphere_virtual_machine.vm.disk[0].size == 40 && vsphere_virtual_machine.vm.disk[0].label == "disk0"
    error_message = "A template clone must keep the disk of the template."
  }
  assert {
    condition     = vsphere_virtual_machine.vm.network_interface[0].adapter_type == "vmxnet3" && !vsphere_virtual_machine.vm.network_interface[0].use_static_mac
    error_message = "The adapter must match the template, with a generated MAC address."
  }
  assert {
    condition     = vsphere_virtual_machine.vm.clone[0].template_uuid == "vm-100" && length(vsphere_virtual_machine.vm.clone[0].customize) == 0
    error_message = "Without guest_customization, the clone must have no customize block."
  }
  assert {
    condition     = length(vsphere_virtual_machine.vm.vtpm) == 0
    error_message = "A template without a vTPM must give a clone without a vTPM."
  }
  assert {
    condition     = !vsphere_virtual_machine.vm.extra_config_reboot_required
    error_message = "A change to extra_config, such as new cloud-init data, must not restart the virtual machine by default."
  }
}


run "add_disks" {
  command = plan

  variables {
    disks = [
      { size = 60 },
      { size = 10 }, { size = 10 }, { size = 10 }, { size = 10 }, { size = 10 }, { size = 10 },
      { size = 100, thin_provisioned = false, eagerly_scrub = true, disk_mode = "independent_persistent" },
    ]
  }

  assert {
    condition     = vsphere_virtual_machine.vm.disk[0].size == 60
    error_message = "The system disk must grow to 60 GB."
  }
  assert {
    condition     = vsphere_virtual_machine.vm.disk[7].unit_number == 8 && vsphere_virtual_machine.vm.disk[6].unit_number == 6
    error_message = "The eighth disk must skip SCSI unit 7."
  }
  assert {
    condition     = !vsphere_virtual_machine.vm.disk[7].thin_provisioned && vsphere_virtual_machine.vm.disk[7].eagerly_scrub && vsphere_virtual_machine.vm.disk[7].disk_mode == "independent_persistent"
    error_message = "A new disk must use its own settings."
  }
}

run "shrinking_a_disk_fails" {
  command = plan
  variables {
    disks = [{ size = 20 }]
  }
  expect_failures = [vsphere_virtual_machine.vm]
}

run "content_library_needs_a_disk_size" {
  command = plan
  variables {
    image = { id = "item-1", type = "ovf" }
  }
  expect_failures = [vsphere_virtual_machine.vm]
}

run "content_library_with_size" {
  command = plan

  variables {
    image    = { id = "item-1", type = "ovf" }
    firmware = "efi"
    disks    = [{ size = 80 }]
    network_interfaces = [
      { network_id = "network-1" },
      { network_id = "network-2", adapter_type = "e1000e", mac_address = "00:50:56:00:00:01" },
    ]
  }

  assert {
    condition     = vsphere_virtual_machine.vm.disk[0].size == 80 && vsphere_virtual_machine.vm.disk[0].thin_provisioned
    error_message = "A content library clone must get a thin disk of the given size."
  }
  assert {
    condition     = vsphere_virtual_machine.vm.network_interface[0].adapter_type == "vmxnet3" && vsphere_virtual_machine.vm.network_interface[1].adapter_type == "e1000e"
    error_message = "The adapters must default to vmxnet3 and keep a given type."
  }
  assert {
    condition     = vsphere_virtual_machine.vm.network_interface[1].use_static_mac && vsphere_virtual_machine.vm.network_interface[1].mac_address == "00:50:56:00:00:01"
    error_message = "A given MAC address must be static."
  }
}

run "windows_customization" {
  command = plan

  variables {
    image = {
      id                      = "vm-200"
      type                    = "template"
      guest_id                = "windows2022srvNext_64Guest"
      firmware                = "efi"
      efi_secure_boot_enabled = true
      vtpm                    = true
      disks                   = [{ size = 100, thin_provisioned = true, eagerly_scrub = false }]
    }
    network_interfaces = [{ network_id = "network-1" }, { network_id = "network-2" }]
    guest_customization = {
      windows = {
        computer_name         = "app01"
        admin_password        = "secret"
        join_domain           = "example.com"
        domain_admin_user     = "svc-join"
        domain_admin_password = "secret"
        domain_ou             = "OU=Servers,DC=example,DC=com"
      }
      network_interfaces = [{ ipv4_address = "172.16.100.10/24" }]
      ipv4_gateway       = "172.16.100.1"
      dns_server_list    = ["172.16.11.4"]
      dns_suffix_list    = ["example.com"]
    }
  }

  assert {
    condition     = vsphere_virtual_machine.vm.clone[0].customize[0].windows_options[0].computer_name == "app01" && vsphere_virtual_machine.vm.clone[0].customize[0].windows_options[0].domain_ou == "OU=Servers,DC=example,DC=com"
    error_message = "The Windows options must be set."
  }
  assert {
    condition     = length(vsphere_virtual_machine.vm.clone[0].customize[0].network_interface) == 2
    error_message = "There must be one customization interface for each adapter."
  }
  assert {
    condition     = vsphere_virtual_machine.vm.clone[0].customize[0].network_interface[0].ipv4_address == "172.16.100.10" && vsphere_virtual_machine.vm.clone[0].customize[0].network_interface[0].ipv4_netmask == 24
    error_message = "The address must be split into the address and the prefix length."
  }
  assert {
    condition     = vsphere_virtual_machine.vm.clone[0].customize[0].network_interface[1].ipv4_address == null
    error_message = "An adapter without an entry must use DHCP."
  }
  assert {
    condition     = length(vsphere_virtual_machine.vm.vtpm) == 1
    error_message = "A template with a vTPM must give a clone with a vTPM."
  }
}

run "linux_customization" {
  command = plan

  variables {
    guest_customization = {
      linux = {
        host_name = "app01"
        domain    = "example.com"
        time_zone = "Europe/London"
      }
      network_interfaces = [{ ipv4_address = "172.16.100.11/24" }]
      ipv4_gateway       = "172.16.100.1"
    }
  }

  assert {
    condition     = vsphere_virtual_machine.vm.clone[0].customize[0].linux_options[0].host_name == "app01" && vsphere_virtual_machine.vm.clone[0].customize[0].linux_options[0].hw_clock_utc
    error_message = "The Linux options must be set, with the hardware clock in UTC."
  }
  assert {
    condition     = length(vsphere_virtual_machine.vm.clone[0].customize[0].windows_options) == 0
    error_message = "A Linux customization must have no Windows options."
  }
}

run "linux_and_windows_fail" {
  command = plan
  variables {
    guest_customization = {
      linux   = { host_name = "app01", domain = "example.com" }
      windows = { computer_name = "app01" }
    }
  }
  expect_failures = [var.guest_customization]
}

run "gateway_outside_network_fails" {
  command = plan
  variables {
    guest_customization = {
      linux              = { host_name = "app01", domain = "example.com" }
      network_interfaces = [{ ipv4_address = "172.16.100.11/24" }]
      ipv4_gateway       = "172.16.200.1"
    }
  }
  expect_failures = [var.guest_customization]
}

run "domain_join_without_credentials_fails" {
  command = plan
  variables {
    guest_customization = {
      windows = { computer_name = "app01", join_domain = "example.com" }
    }
  }
  expect_failures = [var.guest_customization]
}

run "long_computer_name_fails" {
  command = plan
  variables {
    guest_customization = {
      windows = { computer_name = "a-very-long-computer-name" }
    }
  }
  expect_failures = [var.guest_customization]
}

run "two_datastores_fail" {
  command = plan
  variables {
    datastore_cluster_id = "group-p1"
  }
  expect_failures = [var.datastore_cluster_id]
}

run "linked_clone_of_content_library_fails" {
  command = plan
  variables {
    image        = { id = "item-1", type = "ovf" }
    disks        = [{ size = 80 }]
    linked_clone = true
  }
  expect_failures = [var.linked_clone]
}

run "secure_boot_on_bios_fails" {
  command = plan
  variables {
    firmware = "bios"
  }
  expect_failures = [vsphere_virtual_machine.vm]
}

run "uneven_cores_per_socket_fail" {
  command = plan
  variables {
    num_cpus             = 3
    num_cores_per_socket = 2
  }
  expect_failures = [var.num_cores_per_socket]
}
