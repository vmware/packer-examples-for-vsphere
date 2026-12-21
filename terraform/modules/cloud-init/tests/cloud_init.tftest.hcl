# © Broadcom. All Rights Reserved.
# The term "Broadcom" refers to Broadcom Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-2-Clause

# The rendered metadata and user data, and the input validations. Run with: terraform test

run "dhcp_by_default" {
  command = plan

  variables {
    hostname = "web01"
    users    = [{ name = "ops", ssh_authorized_keys = ["ssh-ed25519 AAAA ops"] }]
  }

  assert {
    condition     = yamldecode(output.metadata)["local-hostname"] == "web01" && yamldecode(output.metadata)["instance-id"] == "web01"
    error_message = "The hostname and the instance ID must be the hostname."
  }
  assert {
    condition     = yamldecode(output.metadata).network.ethernets.ens33 == { dhcp4 = true }
    error_message = "The default interface must be ens33 with DHCP only."
  }
  assert {
    condition     = startswith(output.userdata, "#cloud-config\n")
    error_message = "The user data must start with #cloud-config."
  }
  assert {
    condition = yamldecode(output.userdata).users == [{
      name                = "ops"
      shell               = "/bin/bash"
      lock_passwd         = true
      ssh_authorized_keys = ["ssh-ed25519 AAAA ops"]
      sudo                = ["ALL=(ALL) NOPASSWD:ALL"]
    }]
    error_message = "A user with a key must have a locked password, the key, and passwordless sudo."
  }
}

run "static_address" {
  command = plan

  variables {
    hostname    = "db01"
    instance_id = "db01-1"
    ethernets = [
      { name = "ens33", ipv4_address = "172.16.100.192/24", ipv4_gateway = "172.16.100.1" },
      { name = "ens34", ipv4_address = "10.0.0.5/24", dns_servers = ["10.0.0.2"] },
    ]
    dns_servers = ["172.16.11.4"]
    dns_search  = ["example.com"]
    users = [{
      name               = "ops"
      password_encrypted = "$6$salt$hash"
      sudo               = false
      groups             = ["wheel"]
      primary_group      = "users"
    }]
    cloud_config = { packages = ["htop"] }
  }

  assert {
    condition     = yamldecode(output.metadata)["instance-id"] == "db01-1"
    error_message = "The instance ID must come from instance_id."
  }
  assert {
    condition = yamldecode(output.metadata).network.ethernets.ens33 == {
      dhcp4       = false
      addresses   = ["172.16.100.192/24"]
      routes      = [{ to = "0.0.0.0/0", via = "172.16.100.1" }]
      nameservers = { addresses = ["172.16.11.4"], search = ["example.com"] }
    }
    error_message = "ens33 must have the address, the default route, and the module DNS settings."
  }
  assert {
    condition     = yamldecode(output.metadata).network.ethernets.ens34.nameservers == { addresses = ["10.0.0.2"], search = ["example.com"] }
    error_message = "ens34 must use its own DNS servers."
  }
  assert {
    condition     = !contains(keys(yamldecode(output.metadata).network.ethernets.ens34), "routes")
    error_message = "Only the interface with the gateway may have a default route."
  }
  assert {
    condition = yamldecode(output.userdata).users[0] == {
      name          = "ops"
      shell         = "/bin/bash"
      lock_passwd   = false
      passwd        = "$6$salt$hash"
      groups        = ["wheel"]
      primary_group = "users"
    }
    error_message = "A user with a password and no sudo must have the password, the groups, and no sudo rule."
  }
  assert {
    condition     = yamldecode(output.userdata).packages == ["htop"]
    error_message = "The cloud_config modules must be in the user data."
  }
  assert {
    condition     = base64decode(output.extra_config["guestinfo.metadata"]) == output.metadata && output.extra_config["guestinfo.userdata.encoding"] == "base64"
    error_message = "The guestinfo settings must hold the base64 metadata and user data."
  }
}

run "user_without_sign_in_fails" {
  command = plan
  variables {
    hostname = "web01"
    users    = [{ name = "ops" }]
  }
  expect_failures = [var.users]
}

run "plaintext_password_fails" {
  command = plan
  variables {
    hostname = "web01"
    users    = [{ name = "ops", password_encrypted = "VMware1!" }]
  }
  expect_failures = [var.users]
}

run "gateway_outside_network_fails" {
  command = plan
  variables {
    hostname  = "web01"
    ethernets = [{ name = "ens33", ipv4_address = "172.16.100.192/24", ipv4_gateway = "172.16.101.1" }]
  }
  expect_failures = [var.ethernets]
}

run "two_default_gateways_fail" {
  command = plan
  variables {
    hostname = "web01"
    ethernets = [
      { name = "ens33", ipv4_address = "172.16.100.192/24", ipv4_gateway = "172.16.100.1" },
      { name = "ens34", ipv4_address = "10.0.0.5/24", ipv4_gateway = "10.0.0.1" },
    ]
  }
  expect_failures = [var.ethernets]
}

run "users_in_cloud_config_fail" {
  command = plan
  variables {
    hostname     = "web01"
    cloud_config = { users = [] }
  }
  expect_failures = [var.cloud_config]
}

run "invalid_hostname_fails" {
  command = plan
  variables {
    hostname = "web_01"
  }
  expect_failures = [var.hostname]
}
