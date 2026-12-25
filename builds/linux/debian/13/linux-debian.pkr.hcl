# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

/*
    DESCRIPTION:
    Debian 13 build definition.
    Packer Plugin for VMware vSphere: 'vsphere-iso' builder.
*/

//  BLOCK: packer
//  The Packer configuration.

packer {
  required_version = ">= 1.16.2"
  required_plugins {
    vsphere = {
      source  = "github.com/vmware/vsphere"
      version = ">= 2.5.1, < 3.0.0"
    }
    ansible = {
      source  = "github.com/hashicorp/ansible"
      version = ">= 1.1.6, < 2.0.0"
    }
  }
}

//  BLOCK: locals
//  Defines the local variables.

locals {
  repo_root       = abspath("${path.root}/../../../..")
  build_by        = "Built by: HashiCorp Packer ${packer.version}"
  build_date      = formatdate("YYYY-MM-DD hh:mm ZZZ", timestamp())
  build_timestamp = formatdate("YYYYMMDD-hhmm", timestamp())
  build_commit    = var.build_commit != "" ? var.build_commit : local.build_timestamp
  build_branch    = var.build_branch != "" ? regex_replace(var.build_branch, "[^A-Za-z0-9._-]", "-") : local.build_commit
  build_tag       = var.build_tag != "" ? regex_replace(var.build_tag, "[^A-Za-z0-9._-]", "-") : local.build_commit
  build_release   = var.build_tag == var.build_commit || can(regex("-[0-9]+-g[0-9a-f]+$", var.build_tag)) ? "" : var.build_tag
  build_description = join("\n", compact([
    local.build_release != "" ? "Tag: ${local.build_release}" : "",
    var.build_branch != "" ? "Branch: ${var.build_branch}" : "",
    var.build_commit != "" ? "Commit: ${var.build_commit}" : "",
    "Built on: ${local.build_date}",
    local.build_by,
  ]))
  build_path         = trimprefix(abspath(path.root), "${local.repo_root}/builds/")
  iso_datastore_path = var.iso_datastore_path != "" ? var.iso_datastore_path : "${var.common_iso_datastore_root}/${local.build_path}/amd64"
  iso_paths = {
    content_library = "${var.common_iso_content_library}/${var.iso_content_library_item}/${var.iso_file}",
    datastore       = "[${var.common_iso_datastore}] ${local.iso_datastore_path}/${var.iso_file}"
  }
  manifest_date   = formatdate("YYYYMMDD'T'hhmmss'Z'", timestamp())
  manifest_path   = "${local.repo_root}/manifests/"
  manifest_output = "${local.manifest_path}${local.manifest_date}.json"
  ovf_export_path = "${local.repo_root}/artifacts/${local.vm_name}"
  data_source_content = {
    "/ks.cfg" = templatefile("${abspath(path.root)}/data/ks.pkrtpl.hcl", {
      build_username           = var.build_username
      build_password_encrypted = var.build_password_encrypted
      vm_guest_os_language     = var.vm_guest_os_language
      vm_guest_os_keyboard     = var.vm_guest_os_keyboard
      vm_guest_os_timezone     = var.vm_guest_os_timezone
      vm_guest_os_cloudinit    = var.vm_guest_os_cloudinit
      common_data_source       = var.common_data_source
      network = templatefile("${abspath(path.root)}/data/network.pkrtpl.hcl", {
        device  = var.vm_network_device
        ip      = var.vm_ip_address
        netmask = var.vm_ip_netmask
        gateway = var.vm_ip_gateway
        dns     = var.vm_dns_list
      })
      storage = templatefile("${abspath(path.root)}/data/storage.pkrtpl.hcl", {
        device     = var.vm_disk_device
        swap       = var.vm_disk_use_swap
        partitions = var.vm_disk_partitions
        lvm        = var.vm_disk_lvm
      })
    })
  }
  data_source_command = var.common_data_source == "http" ? "url=http://{{ .HTTPIP }}:{{ .HTTPPort }}/ks.cfg" : "file=/media/ks.cfg"
  static_ip           = var.vm_ip_address != null && var.vm_ip_netmask != null && var.vm_ip_gateway != null
  network_boot_options = local.static_ip ? join(" ", [
    "netcfg/disable_autoconfig=true",
    "netcfg/choose_interface=${var.vm_network_device != null ? var.vm_network_device : "auto"}",
    "netcfg/get_ipaddress=${var.vm_ip_address}",
    "netcfg/get_netmask=${cidrnetmask("${var.vm_ip_address}/${var.vm_ip_netmask}")}",
    "netcfg/get_gateway=${var.vm_ip_gateway}",
    "netcfg/get_nameservers=\"${join(" ", var.vm_dns_list)}\"",
    "netcfg/confirm_static=true",
  ]) : "netcfg/dhcp_timeout=60"
  mount_cdrom_command = "<leftAltOn><f2><leftAltOff> <enter><wait> mount /dev/sr1 /media<enter> <leftAltOn><f1><leftAltOff>"
  mount_cdrom         = var.common_data_source == "http" ? " " : local.mount_cdrom_command
  vm_name             = replace(replace(replace(replace(replace(replace(replace(var.vm_name_pattern, "{family}", var.vm_guest_os_family), "{os}", var.vm_guest_os_name), "{version}", var.vm_guest_os_version), "{branch}", local.build_branch), "{commit}", local.build_commit), "{tag}", local.build_tag), "{date}", formatdate("YYYYMMDD", timestamp()))
  bucket_name         = replace("${var.vm_guest_os_family}-${var.vm_guest_os_name}-${var.vm_guest_os_version}", ".", "")
  bucket_description  = "${var.vm_guest_os_family} ${var.vm_guest_os_name} ${var.vm_guest_os_version}"
  reset_static_ip     = var.vm_ip_address != null && var.vm_ip_reset ? var.vm_ip_address : ""
}

//  BLOCK: source
//  Defines the builder configuration blocks.

source "vsphere-iso" "linux-debian" {

  // vCenter Server Endpoint Settings and Credentials
  vcenter_server      = var.vsphere_endpoint
  username            = var.vsphere_username
  password            = var.vsphere_password
  insecure_connection = var.vsphere_insecure_connection

  // vSphere Settings
  datacenter                     = var.vsphere_datacenter
  cluster                        = var.vsphere_cluster
  host                           = var.vsphere_host
  datastore                      = var.vsphere_datastore
  folder                         = var.vsphere_folder
  resource_pool                  = var.vsphere_resource_pool
  set_host_for_datastore_uploads = var.vsphere_set_host_for_datastore_uploads

  // Virtual Machine Settings
  vm_name              = local.vm_name
  guest_os_type        = var.vm_guest_os_type
  firmware             = var.vm_firmware
  CPUs                 = var.vm_cpu_count
  cpu_cores            = var.vm_cpu_cores
  CPU_hot_plug         = var.vm_cpu_hot_add
  RAM                  = var.vm_mem_size
  RAM_hot_plug         = var.vm_mem_hot_add
  cdrom_type           = var.vm_cdrom_type
  disk_controller_type = var.vm_disk_controller_type
  storage {
    disk_size             = var.vm_disk_size
    disk_thin_provisioned = var.vm_disk_thin_provisioned
  }
  dynamic "storage" {
    for_each = var.vm_disk_additional
    content {
      disk_size             = storage.value
      disk_thin_provisioned = var.vm_disk_thin_provisioned
    }
  }
  network_adapters {
    network      = var.vsphere_network
    network_card = var.vm_network_card
  }
  vm_version           = var.common_vm_version
  remove_cdrom         = var.common_remove_cdrom
  remote_cache_cleanup = var.common_remote_cache_cleanup
  reattach_cdroms      = var.vm_cdrom_count
  tools_upgrade_policy = var.common_tools_upgrade_policy
  notes                = local.build_description

  // Removable Media Settings
  iso_paths    = var.common_iso_content_library_enabled ? [local.iso_paths.content_library] : [local.iso_paths.datastore]
  http_content = var.common_data_source == "http" ? local.data_source_content : null
  cd_content   = var.common_data_source == "disk" ? local.data_source_content : null

  // Boot and Provisioning Settings
  http_ip       = var.common_data_source == "http" ? var.common_http_ip : null
  http_port_min = var.common_data_source == "http" ? var.common_http_port_min : null
  http_port_max = var.common_data_source == "http" ? var.common_http_port_max : null
  boot_order    = var.vm_boot_order
  boot_wait     = var.vm_boot_wait
  boot_command = [
    // This waits for 3 seconds, sends the "c" key, and then waits for another 3 seconds. In the GRUB boot loader, this is used to enter command line mode.
    "<wait3s>c<wait3s>",
    // This types a command to load the Linux kernel from the specified path.
    "linux /install.amd/vmlinuz",
    // This types a string that sets the auto-install/enable option to true. This is used to automate the installation process.
    " auto-install/enable=true",
    // This types a string that sets the debconf/priority option to critical. This is used to minimize the number of questions asked during the installation process.
    " debconf/priority=critical",
    // This types the value of the 'data_source_command' local variable. This is used to specify the kickstart data source configured in the common variables.
    " ${local.data_source_command}",
    // This types the static network settings or, with DHCP, a DHCP timeout of 60 seconds, for a slow DHCP server.
    " ${local.network_boot_options}",
    // This types a string that sets the noprompt option and then sends the "enter" key. This is used to prevent the installer from pausing for user input.
    " noprompt --<enter>",
    // This types a command to load the initial RAM disk from the specified path and then sends the "enter" key.
    "initrd /install.amd/initrd.gz<enter>",
    // This types the "boot" command and then sends the "enter" key. This starts the boot process using the loaded kernel and initial RAM disk.
    "boot<enter>",
    // This waits for 30 seconds. This is typically used to give the system time to boot before sending more commands.
    "<wait30s>",
    // This sends the "enter" key and then waits. This is typically used to dismiss any prompts or messages that appear during boot.
    "<enter><wait>",
    // This sends the "enter" key and then waits. This is typically used to dismiss any prompts or messages that appear during boot.
    "<enter><wait>",
    // This types the value of the `mount_cdrom` local variable. This is typically used to mount the installation media.
    " ${local.mount_cdrom}",
    // This sends four "down arrow" keys and then the "enter" key. This is typically used to select a specific option in a menu.
    "<down><down><down><down><enter>"
  ]
  ip_wait_timeout   = var.common_ip_wait_timeout
  ip_settle_timeout = var.common_ip_settle_timeout
  shutdown_command  = "sudo sh -c 'usermod -L ${var.build_username} && rm -f /etc/sudoers.d/${var.build_username} && shutdown -P now'"
  shutdown_timeout  = var.common_shutdown_timeout

  // Communicator Settings and Credentials
  communicator       = "ssh"
  ssh_proxy_host     = var.communicator_proxy_host
  ssh_proxy_port     = var.communicator_proxy_port
  ssh_proxy_username = var.communicator_proxy_username
  ssh_proxy_password = var.communicator_proxy_password
  ssh_username       = var.build_username
  ssh_password       = var.build_password
  ssh_port           = var.communicator_port
  ssh_timeout        = var.communicator_timeout

  // Template and Content Library Settings
  convert_to_template = var.common_template_conversion
  dynamic "content_library_destination" {
    for_each = var.common_content_library_enabled ? [1] : []
    content {
      library     = var.common_content_library
      description = local.build_description
      ovf         = var.common_content_library_ovf
      destroy     = var.common_content_library_destroy
      skip_import = var.common_content_library_skip_export
    }
  }

  // OVF Export Settings
  dynamic "export" {
    for_each = var.common_ovf_export_enabled ? [1] : []
    content {
      name        = local.vm_name
      force       = var.common_ovf_export_overwrite
      image_files = var.common_ovf_export_image_files
      options = [
        "extraconfig"
      ]
      output_directory = local.ovf_export_path
    }
  }
}

//  BLOCK: build
//  Defines the builders to run, provisioners, and post-processors.

build {
  sources = ["source.vsphere-iso.linux-debian"]

  provisioner "ansible" {
    user          = var.build_username
    galaxy_file   = "${local.repo_root}/ansible/linux-requirements.yml"
    playbook_file = "${local.repo_root}/ansible/linux-playbook.yml"
    roles_path    = "${local.repo_root}/ansible/roles"
    ansible_env_vars = [
      "ANSIBLE_CONFIG=${local.repo_root}/ansible/ansible.cfg",
      "ANSIBLE_ROLES_PATH=${join(":", compact(["${local.repo_root}/ansible/roles", var.ansible_extra_roles_path]))}",
      "GUEST_PROXY_URL=${var.guest_proxy_url == null ? "" : var.guest_proxy_url}",
      "GUEST_NO_PROXY=${var.guest_no_proxy}",
      "ANSIBLE_PYTHON_INTERPRETER=/usr/bin/python3"
    ]
    extra_arguments = [
      "--extra-vars", jsonencode(var.ansible_extra_vars),
      "--extra-vars", jsonencode({ ansible_extra_roles = var.ansible_extra_roles }),
      "--extra-vars", "display_skipped_hosts=false",
      "--extra-vars", "build_username=${var.build_username}",
      "--extra-vars", "build_key='${var.build_key}'",
      "--extra-vars", jsonencode({ guest_users = var.guest_users }),
      "--extra-vars", jsonencode({ additional_packages = var.additional_packages }),
      "--extra-vars", "enable_cloudinit=${var.vm_guest_os_cloudinit}",
      "--extra-vars", "ssh_password_authentication=${var.build_ssh_password_authentication}",
      "--extra-vars", "reset_static_ip=${local.reset_static_ip}",
    ]
  }

  post-processor "manifest" {
    output     = local.manifest_output
    strip_path = true
    strip_time = true
    custom_data = {
      build_username           = var.build_username
      build_date               = local.build_date
      build_version            = var.build_commit
      build_branch             = var.build_branch
      build_tag                = local.build_release
      common_data_source       = var.common_data_source
      common_vm_version        = var.common_vm_version
      vm_cpu_cores             = var.vm_cpu_cores
      vm_cpu_count             = var.vm_cpu_count
      vm_disk_size             = var.vm_disk_size
      vm_disk_thin_provisioned = var.vm_disk_thin_provisioned
      vm_firmware              = var.vm_firmware
      vm_guest_os_type         = var.vm_guest_os_type
      vm_mem_size              = var.vm_mem_size
      vm_network_card          = var.vm_network_card
      vsphere_cluster          = var.vsphere_cluster
      vsphere_host             = var.vsphere_host
      vsphere_datacenter       = var.vsphere_datacenter
      vsphere_datastore        = var.vsphere_datastore
      vsphere_endpoint         = var.vsphere_endpoint
      vsphere_folder           = var.vsphere_folder
    }
  }

  dynamic "hcp_packer_registry" {
    for_each = var.common_hcp_packer_registry_enabled ? [1] : []
    content {
      bucket_name = local.bucket_name
      description = local.bucket_description
      bucket_labels = {
        "os_family" : var.vm_guest_os_family,
        "os_name" : var.vm_guest_os_name,
        "os_version" : var.vm_guest_os_version,
      }
      build_labels = {
        "build_version" : local.build_commit,
        "build_branch" : local.build_branch,
        "packer_version" : packer.version,
      }
    }
  }
}
