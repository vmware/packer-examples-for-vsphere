# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

/*
    DESCRIPTION:
    Microsoft Windows Server 2025 build definition.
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
    tools           = var.vm_tools_iso_path != "" ? var.vm_tools_iso_path : "[] /vmimages/tools-isoimages/${var.vm_guest_os_family}.iso"
  }
  manifest_date   = formatdate("YYYYMMDD'T'hhmmss'Z'", timestamp())
  manifest_path   = "${local.repo_root}/manifests/"
  manifest_output = "${local.manifest_path}${local.manifest_date}.json"
  ovf_export_path = "${local.repo_root}/artifacts"
  vm_name_base    = replace(replace(replace(replace(replace(replace(replace(var.vm_name_pattern, "{family}", var.vm_guest_os_family), "{os}", var.vm_guest_os_name), "{version}", var.vm_guest_os_version), "{branch}", local.build_branch), "{commit}", local.build_commit), "{tag}", local.build_tag), "{date}", formatdate("YYYYMMDD", timestamp()))
  // The settings of each edition. The keys are the source names in the build block.
  editions = {
    "windows-server-standard-core" = {
      vm_name = replace(replace(local.vm_name_base, "{edition}", var.vm_guest_os_edition_standard), "{experience}", var.vm_guest_os_experience_core)
      image   = var.vm_inst_os_image_standard_core
      key     = var.vm_inst_os_key_standard
    }
    "windows-server-standard-dexp" = {
      vm_name = replace(replace(local.vm_name_base, "{edition}", var.vm_guest_os_edition_standard), "{experience}", var.vm_guest_os_experience_desktop)
      image   = var.vm_inst_os_image_standard_desktop
      key     = var.vm_inst_os_key_standard
    }
    "windows-server-datacenter-core" = {
      vm_name = replace(replace(local.vm_name_base, "{edition}", var.vm_guest_os_edition_datacenter), "{experience}", var.vm_guest_os_experience_core)
      image   = var.vm_inst_os_image_datacenter_core
      key     = var.vm_inst_os_key_datacenter
    }
    "windows-server-datacenter-dexp" = {
      vm_name = replace(replace(local.vm_name_base, "{edition}", var.vm_guest_os_edition_datacenter), "{experience}", var.vm_guest_os_experience_desktop)
      image   = var.vm_inst_os_image_datacenter_desktop
      key     = var.vm_inst_os_key_datacenter
    }
  }
  // The answer file of each edition.
  autounattend = {
    for name, edition in local.editions : name => templatefile("${abspath(path.root)}/data/autounattend.pkrtpl.hcl", {
      build_username         = var.build_username
      build_password         = var.build_password
      vm_inst_os_eval        = var.vm_inst_os_eval
      vm_inst_os_language    = var.vm_inst_os_language
      vm_inst_os_keyboard    = var.vm_inst_os_keyboard
      vm_inst_os_image       = edition.image
      vm_inst_os_key         = edition.key
      vm_guest_os_language   = var.vm_guest_os_language
      vm_guest_os_keyboard   = var.vm_guest_os_keyboard
      vm_guest_os_timezone   = var.vm_guest_os_timezone
      windows_init_arguments = local.windows_init_arguments
    })
  }
  bucket_name        = replace("${var.vm_guest_os_family}-${var.vm_guest_os_name}-${var.vm_guest_os_version}", ".", "")
  bucket_description = "${var.vm_guest_os_family} ${var.vm_guest_os_name} ${var.vm_guest_os_version}"

  static_ip = var.vm_ip_address != null && var.vm_ip_netmask != null && var.vm_ip_gateway != null
  windows_init_arguments = local.static_ip ? format(
    " -IPAddress %s -PrefixLength %d -Gateway %s%s",
    var.vm_ip_address,
    var.vm_ip_netmask,
    var.vm_ip_gateway,
    length(var.vm_dns_list) > 0 ? " -DnsServers ${join(",", var.vm_dns_list)}" : ""
  ) : ""
  reset_static_ip = local.static_ip && var.vm_ip_reset ? var.vm_ip_address : ""
}

//  BLOCK: source
//  Defines the builder configuration blocks.

source "vsphere-iso" "windows-server" {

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
  // The build block sets vm_name, cd_content, and export for each edition.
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
    disk_controller_index = 0
    disk_thin_provisioned = var.vm_disk_thin_provisioned
  }
  dynamic "storage" {
    for_each = var.vm_disk_additional
    content {
      disk_size             = storage.value
      disk_controller_index = 0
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
  iso_paths = var.common_iso_content_library_enabled ? [local.iso_paths.content_library, local.iso_paths.tools] : [local.iso_paths.datastore, local.iso_paths.tools]
  cd_files = [
    "${local.repo_root}/scripts/${var.vm_guest_os_family}/"
  ]

  // Boot and Provisioning Settings
  http_port_min     = var.common_http_port_min
  http_port_max     = var.common_http_port_max
  boot_order        = var.vm_boot_order
  boot_wait         = var.vm_boot_wait
  boot_command      = var.vm_boot_command
  ip_wait_address   = local.static_ip ? "${var.vm_ip_address}/32" : null
  ip_wait_timeout   = var.common_ip_wait_timeout
  ip_settle_timeout = var.common_ip_settle_timeout
  shutdown_command  = var.vm_sysprep ? "schtasks.exe /run /tn packer-sysprep" : var.vm_shutdown_command
  shutdown_timeout  = var.common_shutdown_timeout

  // Communicator Settings and Credentials
  communicator   = "winrm"
  winrm_username = var.build_username
  winrm_password = var.build_password
  winrm_port     = var.communicator_port
  winrm_timeout  = var.communicator_timeout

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
}

//  BLOCK: build
//  Defines the builders to run, provisioners, and post-processors.

build {
  source "vsphere-iso.windows-server" {
    name       = "windows-server-standard-core"
    vm_name    = local.editions["windows-server-standard-core"].vm_name
    cd_content = { "autounattend.xml" = local.autounattend["windows-server-standard-core"] }
    dynamic "export" {
      for_each = var.common_ovf_export_enabled ? [1] : []
      content {
        name        = local.editions["windows-server-standard-core"].vm_name
        force       = var.common_ovf_export_overwrite
        image_files = var.common_ovf_export_image_files
        options = [
          "extraconfig"
        ]
        output_directory = "${local.ovf_export_path}/${local.editions["windows-server-standard-core"].vm_name}"
      }
    }
  }

  source "vsphere-iso.windows-server" {
    name       = "windows-server-standard-dexp"
    vm_name    = local.editions["windows-server-standard-dexp"].vm_name
    cd_content = { "autounattend.xml" = local.autounattend["windows-server-standard-dexp"] }
    dynamic "export" {
      for_each = var.common_ovf_export_enabled ? [1] : []
      content {
        name        = local.editions["windows-server-standard-dexp"].vm_name
        force       = var.common_ovf_export_overwrite
        image_files = var.common_ovf_export_image_files
        options = [
          "extraconfig"
        ]
        output_directory = "${local.ovf_export_path}/${local.editions["windows-server-standard-dexp"].vm_name}"
      }
    }
  }

  source "vsphere-iso.windows-server" {
    name       = "windows-server-datacenter-core"
    vm_name    = local.editions["windows-server-datacenter-core"].vm_name
    cd_content = { "autounattend.xml" = local.autounattend["windows-server-datacenter-core"] }
    dynamic "export" {
      for_each = var.common_ovf_export_enabled ? [1] : []
      content {
        name        = local.editions["windows-server-datacenter-core"].vm_name
        force       = var.common_ovf_export_overwrite
        image_files = var.common_ovf_export_image_files
        options = [
          "extraconfig"
        ]
        output_directory = "${local.ovf_export_path}/${local.editions["windows-server-datacenter-core"].vm_name}"
      }
    }
  }

  source "vsphere-iso.windows-server" {
    name       = "windows-server-datacenter-dexp"
    vm_name    = local.editions["windows-server-datacenter-dexp"].vm_name
    cd_content = { "autounattend.xml" = local.autounattend["windows-server-datacenter-dexp"] }
    dynamic "export" {
      for_each = var.common_ovf_export_enabled ? [1] : []
      content {
        name        = local.editions["windows-server-datacenter-dexp"].vm_name
        force       = var.common_ovf_export_overwrite
        image_files = var.common_ovf_export_image_files
        options = [
          "extraconfig"
        ]
        output_directory = "${local.ovf_export_path}/${local.editions["windows-server-datacenter-dexp"].vm_name}"
      }
    }
  }

  provisioner "ansible" {
    user          = var.build_username
    galaxy_file   = "${local.repo_root}/ansible/windows-requirements.yml"
    use_proxy     = false
    playbook_file = "${local.repo_root}/ansible/windows-playbook.yml"
    roles_path    = "${local.repo_root}/ansible/roles"
    ansible_env_vars = [
      "ANSIBLE_CONFIG=${local.repo_root}/ansible/ansible.cfg",
      "ANSIBLE_ROLES_PATH=${join(":", compact(["${local.repo_root}/ansible/roles", var.ansible_extra_roles_path]))}",
      "GUEST_PROXY_URL=${var.guest_proxy_url == null ? "" : var.guest_proxy_url}",
      "GUEST_NO_PROXY=${var.guest_no_proxy}",
      "OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES",
      "BUILD_PASSWORD=${var.build_password}",
    ]
    extra_arguments = [
      "--extra-vars", jsonencode(var.ansible_extra_vars),
      "--extra-vars", jsonencode({ ansible_extra_roles = var.ansible_extra_roles }),
      "--extra-vars", "use_proxy=false",
      "--extra-vars", "ansible_connection=winrm",
      "--extra-vars", "ansible_shell_type=cmd",
      "--extra-vars", "ansible_user='${var.build_username}'",
      "--extra-vars", "ansible_password=\"\\u007b\\u007b lookup('ansible.builtin.env', 'BUILD_PASSWORD') \\u007d\\u007d\"",
      "--extra-vars", "ansible_port='${var.communicator_port}'",
      "--extra-vars", "build_username='${var.build_username}'",
      "--extra-vars", "reset_static_ip=${local.reset_static_ip}",
      "--extra-vars", "windows_sysprep=${var.vm_sysprep}",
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
