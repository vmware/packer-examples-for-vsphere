---
icon: octicons/gear-24
---

# Configure Your Environment

## Example Variables

The project includes example variables files that you can use as a starting point for your own
configuration.

The [variables][packer-variables] are defined in `.pkrvars.hcl` files.

Run the config script `./config.sh` to copy the `.pkrvars.hcl.example` files to a `config`
directory.

```shell
./config.sh
```

The `config/` folder is the default folder. You can override the default by passing an alternate
value as the first argument. A relative path is resolved from the current directory.

If the folder already has `.hcl` files, the script moves them to a `backup.<timestamp>` folder
inside it first. If any example file fails to copy, the folder is left unchanged.

You can set the region for your configuration and build scripts by passing the region code as an
argument to the scripts. Here are examples for two regions:

1. For San Francisco, CA (`us-west-1`), run:

      ```shell
      ./config.sh us-west-1
      ./build.sh us-west-1
      ```

2. For Los Angeles, CA (`us-west-2`), run:

      ```shell
      ./config.sh us-west-2
      ./build.sh us-west-2
      ```

## Configuration Variables

### Build

Edit the `config/build.pkrvars.hcl` file to configure the credentials for the default account on
machine images.

!!! tip "Example Passwords and Keys."

    Replace the example passwords and keys.

    Passwords, keys, and other secrets in the configuration files must not contain `{{`, which the
    Packer plugins read as the start of a template. Packer rejects a value that contains it.

```hcl linenums="1" title="config/build.pkrvars.hcl" hl_lines="1"
--8<-- "./builds/build.pkrvars.hcl.example:10:100"
```

You can also override the `build_key` value with contents of a file.

```hcl title="config/build.pkrvars.hcl"
build_key = file("${path.root}/config/ssh/build_id_ecdsa.pub")
```

Generate a SHA-512 encrypted password for the `build_password_encrypted` using OpenSSL.

```shell
SALT=$(openssl rand -base64 6); \
ENCRYPTED_PASSWORD=$(echo -n "<your_password>" | openssl passwd -6 -stdin -salt $SALT); \
echo "Generated Salt: $SALT"; \
echo "Encrypted Password: $ENCRYPTED_PASSWORD"
```

The following output is displayed:

```shell
Generated Salt: <generated_salt>
Encrypted Password: <encrypted_password>
```

Generate a public key for the `build_key` for public key authentication.

```shell
ssh-keygen -t ecdsa -b 521 -C "<name@example.com>"
```

The following output is displayed:

```shell
Generating public/private ecdsa key pair.
Enter file in which to save the key (/Users/example/.ssh/id_ecdsa):
Enter passphrase (empty for no passphrase): **************
Enter same passphrase again: **************
Your identification has been saved in /Users/example/.ssh/id_ecdsa.
Your public key has been saved in /Users/example/.ssh/id_ecdsa.pub.
```

The content of the public key, `build_key`, is added the key to the `~/.ssh/authorized_keys` file of
the `build_username` on the Linux guest operating systems.

When a Linux build ends, it locks the password of the `build_username` and removes its `sudo` rule,
so the templates don't keep the build credentials. The account stays, without administrator rights,
and only the `build_key` can sign in with it.

The SSH daemon has the same settings on every Linux template: `root` can't sign in, and X11
forwarding and keyboard-interactive authentication are off.

The Linux templates keep SSH password authentication on by default. To allow only public key
authentication in the templates, set `build_ssh_password_authentication` to `false`.

```hcl title="config/build.pkrvars.hcl"
build_ssh_password_authentication = false
```

The build still signs in with the `build_password`, and turns off password and keyboard-interactive
authentication at its end. With cloud-init, the templates also set `ssh_pwauth: false`, which the
user data of a virtual machine can override.

!!! warning "Public Keys"

    Make sure that the accounts you sign in with have a public key, such as the `build_key` or the
    `ssh_keys` of the `guest_users`, before you turn off password authentication.

### Additional Users

Edit the `config/users.pkrvars.hcl` file to add user accounts to the Linux machine images. The list
is empty by default, so the machine images have no accounts other than the `build_username`, which
signs in only with the `build_key` and can't use `sudo`: it stays in the `wheel` or `sudo` group, but
its password is locked. `root` is locked and can't sign in over SSH.

Each user signs in with the public keys in `ssh_keys`. Their passwords are locked. A user with
`sudo = true` gets a `sudo` rule without a password; `sudo` is `false` by default.

```hcl title="config/users.pkrvars.hcl"
guest_users = [
  {
    name     = "ansible"
    ssh_keys = [file("${path.root}/config/ssh/ansible_id_ed25519.pub")]
    sudo     = true
  }
]
```

You can also add the users when you deploy a virtual machine, with cloud-init user data, so that
the machine images don't keep them. This needs a machine image built with
[cloud-init](#cloud-init).

!!! warning "Administrator Account"

    Guest customization can't add users. To manage virtual machines that you deploy with guest
    customization, add a user with `sudo = true` to `guest_users`.

???+ warning "Ansible Account"

    Earlier releases added an `ansible` account with the `ansible_key` to every Linux machine
    image. To keep it, add it to `guest_users` as in the example, and remove the
    `config/ansible.pkrvars.hcl` file.

### Common

Edit the `config/common.pkrvars.hcl` file to configure the following common variables:

```hcl linenums="1" title="config/common.pkrvars.hcl" hl_lines="1 7 15 20 25 34"
--8<-- "./builds/common.pkrvars.hcl.example:11:45"
```

### Data Source

The default provisioning data source for Linux machine image builds is `http`. This is used to serve
the kickstart files to the Linux guest operating system during the build.

```hcl title="config/common.pkrvars.hcl"
common_data_source = "http"
```

???+ tip "Firewall"

    Packer includes a built-in HTTP server that is used to serve the kickstart files for Linux
    machine image builds.

    If a firewall is enabled on your Packer host, you will need to open `common_http_port_min` through
    `common_http_port_max` ports.

    :fontawesome-brands-linux: **VMware Photon OS**

       ```shell
       iptables -A INPUT -p tcp --match multiport --dports 8000:8099 -j ACCEPT
       ```

    :fontawesome-brands-ubuntu: **Ubuntu**

       ```shell
       sudo ufw allow 8000:8099/tcp
       sudo ufw reload
       ```

You can change the `common_data_source` from `http` to `disk` to build supported Linux machine
images without the need to use Packer's HTTP server. This is useful for environments that may not be
able to route back to the system from which Packer is running. For example, building a machine image
in VMware Cloud on AWS.

```hcl title="config/common.pkrvars.hcl"
common_data_source = "disk"
```

The Packer plugin's `cd_content` option is used when selecting `disk` unless the distribution does
not support a secondary CD-ROM. For distributions that do not support a secondary CD-ROM the
`floppy_content` option is used.

### HTTP Binding

If you need to define a specific IPv4 address from your host for Packer's built-in HTTP server,
modify the `common_http_ip` variable from `null` to a `string` value that matches an IP address on
your Packer host.

```hcl title="config/common.pkrvars.hcl"
common_http_ip = "172.16.11.254"
```

### Proxy (Optional)

`config/proxy.pkrvars.hcl` configures two proxies. Each one is optional.

Packer can reach the guest through a SOCKS proxy. Set `communicator_proxy_host` and
`communicator_proxy_port`. When that proxy requires a login, also set
`communicator_proxy_username` and `communicator_proxy_password`.

The guest can download packages and updates through an HTTP proxy during the build. Set
`guest_proxy_url` to an `http://` or `https://` URL with no path, such as
`http://proxy.example.com:3128`. Set `guest_no_proxy` to the hosts and domains that skip the
proxy, separated by commas, such as `.example.com,172.16.11.0/24`.

The guest proxy lasts only for the build.

- On Linux, Ansible sets `http_proxy`, `https_proxy`, and `no_proxy` in the environment of each
  task. Those values are not written on the guest.
- On Windows, the build sets the WinHTTP proxy, which Windows Update uses to search, and a
  device-wide Windows proxy, which Delivery Optimization uses to download the updates. Before
  the virtual machine shuts down, the build runs `netsh winhttp reset proxy` and removes the
  Windows proxy. Both use the host and port from `guest_proxy_url` and do not send a username or
  password. A leading dot such as
  `.example.com` becomes `*.example.com`, and an IPv4 prefix such as `192.168.84.0/22` becomes
  one wildcard per included network, such as `192.168.84.*`. WinHTTP rejects those entries
  unchanged, and Windows Update then fails its search.

`./set-envvars.sh` asks for these settings when you choose to configure a proxy. Leave a prompt
blank to keep the value from this file.

```hcl linenums="1" title="config/proxy.pkrvars.hcl" hl_lines="1"
--8<-- "./builds/proxy.pkrvars.hcl.example:10:100"
```

### VMware vSphere

Edit the `builds/vsphere.pkrvars.hcl` file to configure the following:

```hcl linenums="1" title="config/vsphere.pkrvars.hcl" hl_lines="1 7"
--8<-- "./builds/vsphere.pkrvars.hcl.example:10:42"
```

???- note "vSphere Distributed Resource Scheduler Disabled or Standalone ESXi Hosts"

    When targeting standalone ESXi hosts or vSphere clusters with vSphere DRS disabled, you must
    set the `vsphere_host` variable.

    **Example** (vSphere Clusters with vSphere DRS Disabled):

    ```hcl title="config/vsphere.pkrvars.hcl"
    ...
    vsphere_datacenter = "sfo-w01-dc01"
    vsphere_cluster    = "sfo-w01-cl01"
    vsphere_host       = "sfo-w01-esx01"
    vsphere_folder     = "sfo-w01-fd-templates"
    ...
    ```

    **Example** (Standalone ESXi Host Managed by vCenter Server):

    For a standalone ESXi host, managed by vCenter Server, comment or remove `vsphere_cluster`.

    ```hcl title="config/vsphere.pkrvars.hcl"
    ...
    vsphere_datacenter = "sfo-w01-dc01"
    //vsphere_cluster  = "sfo-w01-cl01"
    vsphere_host       = "sfo-w01-esx01"
    vsphere_folder     = "sfo-w01-fd-templates"
    vsphere_datacenter = "sfo-w01-dc01"
    //vsphere_cluster  = "sfo-w01-cl01"
    vsphere_host       = "sfo-w01-esx01"
    vsphere_folder     = "sfo-w01-fd-templates"
    ```

### Machine Images

Edit each `config/<type>-<build>-<version>.pkrvars.hcl` files to configure the following virtual
machine hardware settings, as required:

```hcl linenums="1" title="config/linux-photon-5.pkrvars.hcl" hl_lines="1 5 8 11"
--8<-- "./builds/linux/photon/5/linux-photon.pkrvars.hcl.example:10:100"
```

???+ note

    All `variables.auto.pkrvars.hcl` default to using:

    - VMware Paravirtual SCSI controller storage device
    - VMXNET 3 network card device
    - EFI Secure Boot firmware
    - CD-ROM Type
    - CD-ROM Count
    - CPU Core and Count
    - Memory size
    - Disk Drive Size
    - Communicator Port (22 SSH, 5985 RDP)

#### Additional Disks

To add disks, for example for data or logs, set `vm_disk_additional` to their sizes in MB. The disks
use the same controller and provisioning as the first disk.

```hcl title="config/linux-rocky-10.pkrvars.hcl"
vm_disk_additional = [20480, 10240]
```

The operating system is installed on the first disk only, so the additional disks are left
unpartitioned. Partition and format them on the virtual machines, for example with the user data of
cloud-init. On Windows Server, the default SAN policy also keeps them offline, so bring them online
first, for example with `Set-Disk -Number 1 -IsOffline $false`.

#### Template Names

The virtual machine and template are named from `vm_name_pattern`. The default is
`{family}-{os}-{version}`. The Windows builds add `{edition}`, and the Windows Server builds also
add `{experience}`, so each edition has its own name.

The default name doesn't change between builds, so each build replaces the previous template and
the virtual machines deploy the latest one. To keep a template for each build, add `{commit}`,
`{tag}`, or `{date}` to the pattern.

| Token          | Value                                                                              |
| -------------- | ---------------------------------------------------------------------------------- |
| `{family}`     | The guest operating system family (`vm_guest_os_family`).                          |
| `{os}`         | The guest operating system name (`vm_guest_os_name`).                              |
| `{version}`    | The guest operating system version (`vm_guest_os_version`).                        |
| `{edition}`    | The Windows edition. Required on Windows.                                          |
| `{experience}` | The Windows Server experience. Required on Windows Server.                         |
| `{branch}`     | The Git branch, with `/` as `-`.                                                   |
| `{commit}`     | The short commit SHA.                                                              |
| `{tag}`        | The release tag, or the output of `git describe --tags --always` between releases. |
| `{date}`       | The build date, as `YYYYMMDD`.                                                     |

Other letters, digits, `.`, `_`, and `-` are kept. Set the pattern in the variables file of a build:

```hcl title="config/<build>.pkrvars.hcl"
vm_name_pattern = "golden-{os}-{version}-{date}-{commit}"
```

`build.sh` sets the branch, commit, and tag from Git. Without Git, for example in a downloaded
archive or with `packer build`, the Git tokens are a timestamp, for example `20261224-0951`. To
set them yourself, use `build_branch`, `build_commit`, and `build_tag` in a variables file or
`PKR_VAR_build_commit` in the environment.

The template notes show the tag when the commit is a release, the branch, the commit, the build
date, and the Packer version, so you can tell which build a template is from with any pattern.

???+ note

    The names ended in the branch before. To keep that, add `-{branch}` to the end of the default
    pattern.

#### Your Own Ansible Roles

To add your own configuration, such as agents, hardening, or more packages, without changing the
project files, run your own Ansible roles in the build. They run after the `configure` role and before
the `clean` role, with the same connection and privileges.

```hcl title="config/linux-rocky-10.pkrvars.hcl"
ansible_extra_roles_path = "/home/user/ansible/roles"
ansible_extra_roles      = ["monitoring_agent", "hardening"]
ansible_extra_vars = {
  monitoring_agent_server = "monitor.example.com"
}
```

- `ansible_extra_roles_path` adds a path to the roles path. Separate more than one path with a colon.
- `ansible_extra_roles` can also name a role in a collection, such as `example.security.hardening`.
  Install the collections the roles need with `ansible-galaxy collection install`.
- `ansible_extra_vars` passes variables to the roles. It can also change a default of the project
  roles, such as `configure_selinux_state`. The variables that the build sets take precedence. Set it in a
  variables file, not with `-var`, so that it stays a map.
- Set the variables in `config/common.pkrvars.hcl` for every build, or in the file of a build for
  that build only. A role in `config/common.pkrvars.hcl` runs on Linux and Windows.

The project doesn't include a package manager for Windows. To install software on Windows, use a role
of your own. For example, a role that downloads an installer, checks it, and installs it:

```yaml title="roles/example_agent/tasks/main.yml"
- name: Downloading the agent installer.
  ansible.windows.win_get_url:
    url: https://downloads.example.com/agent/agent-x64.msi
    dest: C:\Windows\Temp\agent-x64.msi
    checksum: "<SHA-256 checksum of the installer>"
    checksum_algorithm: sha256

- name: Installing the agent.
  ansible.windows.win_package:
    path: C:\Windows\Temp\agent-x64.msi
    state: present

- name: Removing the agent installer.
  ansible.windows.win_file:
    path: C:\Windows\Temp\agent-x64.msi
    state: absent
```

Install and use a package manager, such as Chocolatey or WinGet, the same way, in a role of your own.

### Linux Specific

#### Additional Packages

Set `additional_packages` in the variables file of a build to install more packages. Ansible installs
them after the updates, from any repository that the build sets up, such as EPEL on Red Hat Enterprise
Linux and its derivatives.

```hcl title="config/<build>.pkrvars.hcl"
additional_packages = ["git", "make", "vim"]
```

The `base` role also installs a list of packages for each distribution (`base_additional_packages`).
To install a different list, replace it in `ansible_extra_vars` with a map by operating system family.
Refer to [Your Own Ansible Roles](#your-own-ansible-roles).

#### cloud-init

cloud-init is off by default. The build turns it off in the machine image, so a virtual machine
deployed from it ignores cloud-init data and gets its hostname and network from guest customization.

To deploy virtual machines with cloud-init, set `vm_guest_os_cloudinit` to `true`. The machine image
then reads the metadata and user data from the VMware data source, and doesn't add the default user
of the distribution, such as `fedora`. Add users in the user data.

```hcl title="config/linux-rocky-10.pkrvars.hcl"
vm_guest_os_cloudinit = true
```

A virtual machine deployed with cloud-init metadata, as the Terraform examples pass, or with a guest
customization specification reports `done` for `cloud-init status --long`. Without either, cloud-init
finds no data and uses its fallback data source, so it reports `degraded done` with the warning "Used
fallback datasource". This is expected.

#### Red Hat Subscription Manager

Edit the `config/rhsm.pkrvars.hcl` file to configure the activation key and organization for your
Red Hat Subscription Manager account.

```hcl linenums="1" title="config/rhsm.pkrvars.hcl" hl_lines="1"
--8<-- "./builds/rhsm.pkrvars.hcl.example:11:100"
```

These variables are **only** used if you are performing a Red Hat Enterprise Linux Server build and
are used to register the image with Red Hat Subscription Manager during the build for system updates
and package installation.

Before the build completes, the machine image is disconnected from Red Hat Subscription Manager.

To build without registering, for example with Red Hat Satellite or a local mirror that the image
already uses, leave `rhsm_activation_key` empty. The build then updates the image
and installs the packages from the repositories that are already configured, and doesn't install EPEL,
which needs the CodeReady Builder repository. Without any configured repository, the image keeps the
packages from the ISO.

To leave out EPEL on Red Hat Enterprise Linux and its derivatives, set `base_epel_enabled` to `false`
in `ansible/roles/base/defaults/main.yml`.

#### SUSE Customer Connect

Edit the `config/scc.pkrvars.hcl` file to configure the following credentials for your SUSE Customer
Connect account.

```hcl linenums="1" title="config/scc.pkrvars.hcl" hl_lines="1"
--8<-- "./builds/scc.pkrvars.hcl.example:10:100"
```

These variables are **only** used if you are performing a SUSE Linux Enterprise Server build and are
used to register the image with SUSE Customer Connect during the build for system updates and
package installation.

Before the build completes, the machine image is unregistered from SUSE Customer Connect.

#### Network Customization

!!! note

    Static IP assignment is available for certain Linux machine images and for all Windows machine
    images.

    For details on which operating systems are compatible, please refer to the [Linux Distributions]
    and [Microsoft Windows] tables.

Edit the `config/network.pkrvars.hcl` file to configure a static IP address:

- IPv4 address, netmask, and gateway.
- DNS list.

By default, the network is set to use DHCP for its configuration.

```hcl title="config/network.pkrvars.hcl"
vm_ip_address = "172.16.100.192"
vm_ip_netmask = 24
vm_ip_gateway = "172.16.100.1"
vm_dns_list   = [ "172.16.11.4", "172.16.11.5" ]
```

For Windows, the static IP address is set at the first logon and reset to DHCP at the end of the
build, so that virtual machines deployed from the machine image don't reuse it. To keep the static IP
address in the machine image, add `vm_ip_reset = false`.

#### Storage Customization

!!! note

    Storage settings are available for certain Linux machine images.

    For details on which distributions are compatible, please refer to the [Linux Distributions]
    table.

Edit the `config/linux-storage.pkrvars.hcl` file to configure a partitioning scheme:

- Disk device and whether to use a swap partition.
- Disk partitions and related settings.
- Logical volumes and related settings (optional).

```hcl linenums="1" title="config/linux-storage.pkrvars.hcl" hl_lines="1"
--8<-- "./builds/linux-storage.pkrvars.hcl.example:10:100"
```

???+ note

    Setting `size = -1` can also be used for the last partition (Logical Volume) of `vm_disk_lvm` so
    that it fills the remaining space of the Volume Group.

### Windows Specific

#### VMware Tools

The Windows builds install VMware Tools from the ISO of the ESX host,
`[] /vmimages/tools-isoimages/windows.iso`. To install another version, upload its `windows.iso` to a
datastore or a content library, and set `vm_tools_iso_path` to its path.

=== ":material-database: &nbsp; Datastore"

    ```hcl title="config/windows-server-2025.pkrvars.hcl"
    vm_tools_iso_path = "[sfo-w01-cl01-ds-nfs01] iso/vmware-tools/13.0.5/windows.iso"
    ```

=== ":material-library-shelves: &nbsp; Content Library"

    ```hcl title="config/windows-server-2025.pkrvars.hcl"
    vm_tools_iso_path = "sfo-w01-lib01/vmware-tools-13.0.5/windows.iso"
    ```

Windows Setup loads the VMware Paravirtual SCSI driver from the ISO to find the disk, so the ISO must
include `Program Files\VMware\VMware Tools\Drivers\pvscsi\Win8\amd64`.

[//]: Links
[packer-variables]: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/variables
[Linux Distributions]: ../index.md#linux-distributions
[Microsoft Windows]: ../index.md#microsoft-windows
