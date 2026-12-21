# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

##################################################################################
# LOCALS
##################################################################################

locals {
  # The network configuration (version 2) and the instance metadata for the VMware datasource.
  ethernets = {
    for ethernet in var.ethernets : ethernet.name => merge(
      { dhcp4 = ethernet.ipv4_address == null },
      length(compact([ethernet.ipv4_address, ethernet.ipv6_address])) > 0 ? {
        addresses = compact([ethernet.ipv4_address, ethernet.ipv6_address])
      } : {},
      # "default" works only with netplan; 0.0.0.0/0 and ::/0 work with every network renderer.
      length(compact([ethernet.ipv4_gateway, ethernet.ipv6_gateway])) > 0 ? {
        routes = concat(
          ethernet.ipv4_gateway != null ? [{ to = "0.0.0.0/0", via = ethernet.ipv4_gateway }] : [],
          ethernet.ipv6_gateway != null ? [{ to = "::/0", via = ethernet.ipv6_gateway }] : [],
        )
      } : {},
      length(coalesce(ethernet.dns_servers, var.dns_servers)) > 0 ? {
        nameservers = merge(
          { addresses = coalesce(ethernet.dns_servers, var.dns_servers) },
          length(coalesce(ethernet.dns_search, var.dns_search, [])) > 0 ? { search = coalesce(ethernet.dns_search, var.dns_search) } : {},
        )
      } : {},
    )
  }

  metadata = yamlencode({
    instance-id    = coalesce(var.instance_id, var.hostname)
    local-hostname = var.hostname
    network = {
      version   = 2
      ethernets = local.ethernets
    }
  })

  users = [
    for user in var.users : merge(
      {
        name        = user.name
        shell       = user.shell
        lock_passwd = user.password_encrypted == null
      },
      user.password_encrypted != null ? { passwd = user.password_encrypted } : {},
      length(user.ssh_authorized_keys) > 0 ? { ssh_authorized_keys = user.ssh_authorized_keys } : {},
      user.sudo ? { sudo = ["ALL=(ALL) NOPASSWD:ALL"] } : {},
      length(user.groups) > 0 ? { groups = user.groups } : {},
      user.primary_group != null ? { primary_group = user.primary_group } : {},
    )
  ]

  userdata = "#cloud-config\n${yamlencode(merge(var.cloud_config, { users = local.users }))}"
}
