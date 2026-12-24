# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

/*
    DESCRIPTION:
    Red Hat Enterprise Linux 10 input variables.
    Packer Plugin for VMware vSphere: 'vsphere-iso' builder.
*/

//  BLOCK: variable
//  Defines the input variables.

// Red Hat Subscription Manager Credentials

variable "rhsm_activation_key" {
  type        = string
  description = "The activation key for Red Hat Subscription Manager. Leave it empty to build without registering, with the repositories that are already configured."
  sensitive   = true
  default     = ""
  validation {
    condition     = var.rhsm_activation_key == null || !strcontains(var.rhsm_activation_key, "{{")
    error_message = "The rhsm_activation_key must not contain \"{{\", which the Packer plugins read as the start of a template."
  }
}

variable "rhsm_organization" {
  type        = string
  description = "The organization ID for Red Hat Subscription Manager. Numeric value (e.g., 1234567)."
  sensitive   = true
  default     = ""
  validation {
    condition     = var.rhsm_organization == null || !strcontains(var.rhsm_organization, "{{")
    error_message = "The rhsm_organization must not contain \"{{\", which the Packer plugins read as the start of a template."
  }
}

// vSphere Credentials

variable "vsphere_endpoint" {
  type        = string
  description = "The fully qualified domain name or IP address of the vCenter Server instance."
}

variable "vsphere_username" {
  type        = string
  description = "The username to login to the vCenter Server instance."
  sensitive   = true
  validation {
    condition     = var.vsphere_username == null || !strcontains(var.vsphere_username, "{{")
    error_message = "The vsphere_username must not contain \"{{\", which the Packer plugins read as the start of a template."
  }
}

variable "vsphere_password" {
  type        = string
  description = "The password for the login to the vCenter Server instance."
  sensitive   = true
  validation {
    condition     = var.vsphere_password == null || !strcontains(var.vsphere_password, "{{")
    error_message = "The vsphere_password must not contain \"{{\", which the Packer plugins read as the start of a template."
  }
}

variable "vsphere_insecure_connection" {
  type        = bool
  description = "Do not validate vCenter Server TLS certificate."
}

// vSphere Settings

variable "vsphere_datacenter" {
  type        = string
  description = "The name of the target vSphere datacenter."
  default     = ""
}

variable "vsphere_cluster" {
  type        = string
  description = "The name of the target vSphere cluster."
  default     = ""
}

variable "vsphere_host" {
  type        = string
  description = "The name of the target ESXi host."
  default     = ""
}

variable "vsphere_datastore" {
  type        = string
  description = "The name of the target vSphere datastore."
}

variable "vsphere_network" {
  type        = string
  description = "The name of the target vSphere network segment."
}

variable "vsphere_folder" {
  type        = string
  description = "The name of the target vSphere folder."
  default     = ""
}

variable "vsphere_resource_pool" {
  type        = string
  description = "The name of the target vSphere resource pool."
  default     = ""
}

variable "vsphere_set_host_for_datastore_uploads" {
  type        = bool
  description = "Set this to true if packer should use the host for uploading files to the datastore."
  default     = false
}

// Virtual Machine Settings

variable "vm_guest_os_language" {
  type        = string
  description = "The guest operating system language."
  default     = "en_US"
}

variable "vm_guest_os_keyboard" {
  type        = string
  description = "The guest operating system keyboard input."
  default     = "us"
}

variable "vm_guest_os_timezone" {
  type        = string
  description = "The guest operating system timezone."
  default     = "UTC"
}

variable "vm_guest_os_family" {
  type        = string
  description = "The guest operating system family. Used for naming and VMware Tools."
  default     = "linux"
}

variable "vm_guest_os_name" {
  type        = string
  description = "The guest operating system name. Used for naming."
}

variable "vm_guest_os_version" {
  type        = string
  description = "The guest operating system version. Used for naming."
}

variable "vm_guest_os_type" {
  type        = string
  description = "The guest operating system type, also know as guestid."
}

variable "vm_guest_os_cloudinit" {
  type        = bool
  description = "Enable cloud-init for the guest operating system."
  default     = false
}

variable "vm_firmware" {
  type        = string
  description = "The virtual machine firmware, efi or efi-secure. BIOS is not supported."
  default     = "efi-secure"
  validation {
    condition     = contains(["efi", "efi-secure"], var.vm_firmware)
    error_message = "The vm_firmware must be \"efi\" or \"efi-secure\"."
  }
}

variable "vm_cdrom_type" {
  type        = string
  description = "The virtual machine CD-ROM type."
  default     = "sata"
  validation {
    condition     = contains(["ide", "sata"], var.vm_cdrom_type)
    error_message = "The vm_cdrom_type must be \"ide\" or \"sata\"."
  }
}

variable "vm_cdrom_count" {
  type        = string
  description = "The number of virtual CD-ROMs remaining after the build."
  default     = 1
}

variable "vm_cpu_count" {
  type        = number
  description = "The number of virtual CPUs."
  default     = 2
  validation {
    condition     = var.vm_cpu_count >= 1
    error_message = "The vm_cpu_count must be at least 1."
  }
}

variable "vm_cpu_cores" {
  type        = number
  description = "The number of virtual CPUs cores per socket."
  default     = 1
  validation {
    condition     = var.vm_cpu_cores >= 1
    error_message = "The vm_cpu_cores must be at least 1."
  }
}

variable "vm_cpu_hot_add" {
  type        = bool
  description = "Enable hot add CPU."
  default     = false
}

variable "vm_mem_size" {
  type        = number
  description = "The size for the virtual memory in MB."
  default     = 2048
  validation {
    condition     = var.vm_mem_size >= 1
    error_message = "The vm_mem_size must be a positive number of MB."
  }
}

variable "vm_mem_hot_add" {
  type        = bool
  description = "Enable hot add memory."
  default     = false
}

variable "vm_disk_size" {
  type        = number
  description = "The size for the virtual disk in MB."
  default     = 40960
  validation {
    condition     = var.vm_disk_size >= 1
    error_message = "The vm_disk_size must be a positive number of MB."
  }
}

variable "vm_disk_controller_type" {
  type        = list(string)
  description = "The virtual disk controller types in sequence."
  default     = ["pvscsi"]
  validation {
    condition     = length(var.vm_disk_controller_type) > 0 && alltrue([for type in var.vm_disk_controller_type : contains(["pvscsi", "lsilogic", "lsilogic-sas", "scsi", "nvme", "sata"], type)])
    error_message = "Each vm_disk_controller_type must be \"pvscsi\", \"lsilogic\", \"lsilogic-sas\", \"scsi\", \"nvme\", or \"sata\"."
  }
}

variable "vm_disk_thin_provisioned" {
  type        = bool
  description = "Thin provision the virtual disk."
  default     = true
}

variable "vm_disk_additional" {
  type        = list(number)
  description = "The sizes of the additional virtual disks in MB. The disks are added unpartitioned."
  default     = []
  validation {
    condition     = alltrue([for size in var.vm_disk_additional : size >= 1])
    error_message = "Each size in vm_disk_additional must be a positive number of MB."
  }
}

variable "vm_network_card" {
  type        = string
  description = "The virtual network card type."
  default     = "vmxnet3"
  validation {
    condition     = contains(["vmxnet3", "e1000e", "e1000", "pcnet32", "vmxnet2", "vmxnet"], var.vm_network_card)
    error_message = "The vm_network_card must be a vSphere network adapter type, such as \"vmxnet3\" or \"e1000e\"."
  }
}

variable "common_vm_version" {
  type        = number
  description = "The vSphere virtual hardware version."
}

variable "common_tools_upgrade_policy" {
  type        = bool
  description = "Upgrade VMware Tools on reboot."
  default     = true
}

variable "common_remove_cdrom" {
  type        = bool
  description = "Remove the virtual CD-ROM(s)."
  default     = true
}

variable "common_remote_cache_cleanup" {
  type        = bool
  description = "Remove the files that the build uploads to a datastore at the end of the build."
  default     = true
}

// Template Name Settings

variable "build_branch" {
  type        = string
  description = "The branch for the notes and the {branch} token. Set by build.sh."
  default     = ""
}

variable "build_commit" {
  type        = string
  description = "The short commit SHA for the notes and the {commit} token. Set by build.sh."
  default     = ""
  validation {
    condition     = can(regex("^[A-Za-z0-9._-]*$", var.build_commit))
    error_message = "The build_commit can contain only letters, digits, \".\", \"_\", and \"-\"."
  }
}

variable "build_tag" {
  type        = string
  description = "The output of 'git describe --tags --always' for the notes and the {tag} token. Set by build.sh."
  default     = ""
}

variable "vm_name_pattern" {
  type        = string
  description = "The name of the virtual machine and template. Tokens: {family}, {os}, {version}, {branch}, {commit}, {tag}, and {date}. Other text is kept."
  default     = "{family}-{os}-{version}"
  validation {
    condition     = can(regex("^[A-Za-z0-9._-]+$", regex_replace(var.vm_name_pattern, "[{](family|os|version|branch|commit|tag|date)[}]", "x")))
    error_message = "The vm_name_pattern can contain only the tokens, letters, digits, \".\", \"_\", and \"-\"."
  }
}

// Template and Content Library Settings

variable "common_template_conversion" {
  type        = bool
  description = "Convert the virtual machine to template. Must be 'false' for content library."
  default     = false
}

variable "common_content_library_enabled" {
  type        = bool
  description = "Import the virtual machine into the vSphere content library."
  default     = true
}

variable "common_content_library" {
  type        = string
  description = "The name of the target vSphere content library, if enabled."
  default     = null
}

variable "common_content_library_ovf" {
  type        = bool
  description = "Export to content library as an OVF template."
  default     = true
}

variable "common_content_library_destroy" {
  type        = bool
  description = "Delete the virtual machine after exporting to the content library."
  default     = true
}

variable "common_content_library_skip_export" {
  type        = bool
  description = "Skip exporting the virtual machine to the content library. Option allows for testing/debugging without saving the machine image."
  default     = false
}

// OVF Export Settings

variable "common_ovf_export_enabled" {
  type        = bool
  description = "Enable OVF artifact export."
  default     = false
}

variable "common_ovf_export_overwrite" {
  type        = bool
  description = "Overwrite existing OVF artifact."
  default     = true
}

variable "common_ovf_export_image_files" {
  type        = bool
  description = "Export image files in the OVF artifact."
  default     = true
}

// Removable Media Settings

variable "common_iso_content_library_enabled" {
  type        = bool
  description = "Import the guest operating system ISO into the vSphere content library."
  default     = false
}

variable "common_iso_content_library" {
  type        = string
  description = "The name of the target vSphere content library for the guest operating system ISO."
}

variable "common_iso_datastore" {
  type        = string
  description = "The name of the target vSphere datastore for the guest operating system ISO."
}

variable "common_iso_datastore_root" {
  type        = string
  description = "The directory on the datastore for the guest operating system ISOs. Each build uses <root>/<family>/<os>/<version>/amd64."
  default     = "iso"
}

variable "iso_datastore_path" {
  type        = string
  description = "The path on the datastore for the guest operating system ISO. Empty to use the path from common_iso_datastore_root and the build directory."
  default     = ""
}

variable "iso_file" {
  type        = string
  description = "The file name of the guest operating system ISO."
}

variable "iso_content_library_item" {
  type        = string
  description = "The vSphere content library item name for the guest operating system ISO."
}

// Boot Settings

variable "common_data_source" {
  type        = string
  description = "The provisioning data source. One of `http` or `disk`."
  validation {
    condition     = contains(["http", "disk"], var.common_data_source)
    error_message = "The common_data_source must be \"http\" or \"disk\"."
  }
}

variable "common_http_ip" {
  type        = string
  description = "Define an IP address on the host to use for the HTTP server."
  default     = null
}

variable "common_http_port_min" {
  type        = number
  description = "The start of the HTTP port range."
  validation {
    condition     = var.common_http_port_min >= 1 && var.common_http_port_min <= 65535
    error_message = "The common_http_port_min must be a port number from 1 to 65535."
  }
}

variable "common_http_port_max" {
  type        = number
  description = "The end of the HTTP port range."
  validation {
    condition     = var.common_http_port_max >= 1 && var.common_http_port_max <= 65535
    error_message = "The common_http_port_max must be a port number from 1 to 65535."
  }
}

variable "vm_boot_order" {
  type        = string
  description = "The boot order for virtual machines devices."
  default     = "disk,cdrom"
}

variable "vm_boot_wait" {
  type        = string
  description = "The time to wait before boot."
  default     = "2s"
}

variable "common_ip_wait_timeout" {
  type        = string
  description = "Time to wait for guest operating system IP address response."
}

variable "common_ip_settle_timeout" {
  type        = string
  description = "Time to wait for guest operating system IP to settle down."
  default     = "5s"
}

variable "common_shutdown_timeout" {
  type        = string
  description = "Time to wait for guest operating system shutdown."
}

// Communicator Settings and Credentials

variable "build_username" {
  type        = string
  description = "The username to login to the guest operating system."
  sensitive   = true
  validation {
    condition     = can(regex("^[a-z_]([a-z0-9_-]{0,31}|[a-z0-9_-]{0,30}\\$)$", var.build_username))
    error_message = "The build_username must start with a lowercase letter or an underscore, followed by up to 31 lowercase letters, digits, underscores, or hyphens."
  }
}

variable "build_password" {
  type        = string
  description = "The password to login to the guest operating system."
  sensitive   = true
  validation {
    condition     = var.build_password == null || !strcontains(var.build_password, "{{")
    error_message = "The build_password must not contain \"{{\", which the Packer plugins read as the start of a template."
  }
}

variable "build_password_encrypted" {
  type        = string
  description = "The SHA-512 encrypted password to login to the guest operating system."
  sensitive   = true
}

variable "build_key" {
  type        = string
  description = "The public key to login to the guest operating system."
  sensitive   = true
  validation {
    condition     = var.build_key == null || !strcontains(var.build_key, "{{")
    error_message = "The build_key must not contain \"{{\", which the Packer plugins read as the start of a template."
  }
}

variable "build_ssh_password_authentication" {
  type        = bool
  description = "Keep SSH password authentication on in the template. Set to false to allow only key authentication."
  default     = true
}

variable "communicator_proxy_host" {
  type        = string
  description = "The proxy server to use for SSH connection. (Optional)"
  default     = null
}

variable "communicator_proxy_port" {
  type        = number
  description = "The port to connect to the proxy server. (Optional)"
  default     = null
}

variable "communicator_proxy_username" {
  type        = string
  description = "The username to authenticate with the proxy server. (Optional)"
  default     = null
}

variable "communicator_proxy_password" {
  type        = string
  description = "The password to authenticate with the proxy server. (Optional)"
  sensitive   = true
  default     = null
  validation {
    condition     = var.communicator_proxy_password == null || !strcontains(var.communicator_proxy_password, "{{")
    error_message = "The communicator_proxy_password must not contain \"{{\", which the Packer plugins read as the start of a template."
  }
}

variable "guest_proxy_url" {
  type        = string
  description = "The HTTP proxy that the guest operating system uses to download packages and updates during the build, such as http://proxy.example.com:3128. The template doesn't keep it. (Optional)"
  sensitive   = true
  default     = null
  validation {
    condition     = var.guest_proxy_url == null || can(regex("^https?://[^/[:space:]]+/?$", var.guest_proxy_url))
    error_message = "The guest_proxy_url must be an http:// or https:// URL with no path, such as http://proxy.example.com:3128."
  }
}

variable "guest_no_proxy" {
  type        = string
  description = "The hosts and domains that the guest operating system reaches without the proxy during the build, separated by commas. (Optional)"
  default     = ""
}

variable "communicator_port" {
  type        = number
  description = "The port for the communicator protocol."
  default     = 22
  validation {
    condition     = var.communicator_port >= 1 && var.communicator_port <= 65535
    error_message = "The communicator_port must be a port number from 1 to 65535."
  }
}

variable "communicator_timeout" {
  type        = string
  description = "The timeout for the communicator protocol."
  default     = "30m"
}

// Guest Users

variable "guest_users" {
  type = list(object({
    name     = string
    ssh_keys = list(string)
    sudo     = optional(bool, false)
  }))
  description = "The additional users to add to the machine image. Each user signs in with its public keys (ssh_keys), and gets a sudo rule without a password when sudo is true. Their passwords are locked."
  default     = []
  validation {
    condition     = alltrue([for user in var.guest_users : can(regex("^[a-z_]([a-z0-9_-]{0,31}|[a-z0-9_-]{0,30}\\$)$", user.name))])
    error_message = "Each name in guest_users must start with a lowercase letter or an underscore, followed by up to 31 lowercase letters, digits, underscores, or hyphens."
  }
  validation {
    condition     = alltrue([for user in var.guest_users : length(user.ssh_keys) > 0])
    error_message = "Each user in guest_users needs one or more public keys in ssh_keys."
  }
  validation {
    condition     = length(distinct([for user in var.guest_users : user.name])) == length(var.guest_users)
    error_message = "Each user in guest_users needs a different name."
  }
  validation {
    condition     = !strcontains(jsonencode(var.guest_users), "{{")
    error_message = "The guest_users must not contain \"{{\", which the Packer plugins read as the start of a template."
  }
}

// Ansible Settings

variable "ansible_extra_roles_path" {
  type        = string
  description = "A path to more Ansible roles, such as your own. Separate more than one path with a colon."
  default     = ""
}

variable "ansible_extra_roles" {
  type        = list(string)
  description = "The Ansible roles to run after the configure role and before the clean role."
  default     = []
  validation {
    condition     = !strcontains(jsonencode(var.ansible_extra_roles), "{{")
    error_message = "The ansible_extra_roles must not contain \"{{\", which the Packer plugins read as the start of a template."
  }
}

variable "ansible_extra_vars" {
  type        = any
  description = "The variables for the ansible_extra_roles, as a map. The variables that the build sets take precedence."
  default     = {}
  validation {
    condition     = can(keys(var.ansible_extra_vars))
    error_message = "The ansible_extra_vars must be a map."
  }
  validation {
    condition     = !strcontains(jsonencode(var.ansible_extra_vars), "{{")
    error_message = "The ansible_extra_vars must not contain \"{{\", which the Packer plugins read as the start of a template."
  }
}

// HCP Packer Settings

variable "common_hcp_packer_registry_enabled" {
  type        = bool
  description = "Enable the HCP Packer registry."
  default     = false
}
// Additional Settings

variable "additional_packages" {
  type        = list(string)
  description = "Additional packages that Ansible installs after the updates, from any configured repository."
  default     = []
}
