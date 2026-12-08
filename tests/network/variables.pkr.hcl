variable "vm_network_device" {
  type        = string
  description = "The network device of the virtual machine."
  default     = "ens192"
}

variable "vm_ip_address" {
  type        = string
  description = "The IP address of the virtual machine (e.g. 172.16.100.192)."
  default     = null
}

variable "vm_ip_netmask" {
  type        = number
  description = "The netmask of the virtual machine (e.g. 24)."
  default     = null
}

variable "vm_ip_gateway" {
  type        = string
  description = "The gateway of the virtual machine (e.g. 172.16.100.1)."
  default     = null
}

variable "vm_dns_list" {
  type        = list(string)
  description = "The nameservers of the virtual machine."
  default     = []
}

variable "template" {
  type        = string
  description = "The template to render."
}

variable "output_file" {
  type        = string
  description = "The file to write the rendered template to."
}
