---
icon: octicons/play-24
---

# Build the Images

## Using the Build Script

### Interactive Mode

1. Start a build by running the build script (`./build.sh`).

      This example will look for the configuration files in the `config` directory.

      ```shell
      ./build.sh
      ```

       The script displays a menu to initialize a virtual machine image build(s).

       The builds are supported by a JSON configuration file (`project.json`) that includes the details for each guest operating system.

2. Select a guest operating system.

      ```shell
      Select a guest operating system:

      1: Linux
      2: Windows

      Enter q to quit or i for info.
      ```

3. Select a distribution (or edition).

      ```shell
      Select a Linux distribution:

      1: AlmaLinux OS
      2: CentOS
      3: Debian
      4: Fedora Server
      5: Oracle Linux
      6: Red Hat Enterprise Linux
      7: Rocky Linux
      8: SUSE Linux Enterprise Server
      9: Ubuntu Server
      10: VMware Photon OS

      Enter b to go back, or q to quit.
      ```

4. Select a version.

      ```shell
      Select a version:

      1: Ubuntu Server 26.04
      2: Ubuntu Server 24.04
      3: Ubuntu Server 22.04

      Enter b to go back, or q to quit.
      ```

5. The build will start.

      ```shell
      Building a Ubuntu Server 26.04 LTS virtual machine image for VMware vSphere...

      Initializing HashiCorp Packer and required plugins...
      Starting the build of Ubuntu Server 26-04-LTS...
      vsphere-iso.linux-ubuntu: output will be in this color.
      ```

#### Demo

![](../assets/images/build.gif)

### Command-Line Mode

You can also run the build script using command-line options to specify the operating system, distribution, version, and edition, allowing for non-interactive builds. This is useful for automation or scripting purposes.

#### Examples

- Build an Ubuntu Server 26.04 LTS image:

```shell
./build.sh --os "Linux" --dist "Ubuntu Server" --version "26.04" --auto-continue
```

???+ note "Info"
    This will start the build process for Ubuntu Server 26.04 LTS without any user prompts.

- Build a Windows Server 2022 Standard edition image:

```shell
./build.sh --os "Windows" --dist "Windows Server" --version "2022" --edition "Standard" --auto-continue
```

- Build every edition of Windows Server 2025 in one run:

```shell
./build.sh --os "Windows" --dist "Windows Server" --version "2025" --edition "All" --auto-continue
```

???+ note "Info"
    `All` is also offered in the edition menu when a version has more than one edition. Packer builds the editions in parallel.

## Build Script Options

You can use the following options with the script.

| Option            | Short Form     | Description                                                     |
| ----------------- | -------------- | --------------------------------------------------------------- |
| `--help`          | `-h`, `-H`     | Display the help.                                               |
| `--deps`          | `-d`, `-D`     | Run a dependency check before running a build.                  |
| `--json`          | `-j`, `-J`     | Override the default JSON configuration file.                   |
| `--show`          | `-s`, `-S`     | Display the command that the script uses to initialize a build. |
| `--os`            |                | Specify the operating system (`Linux` or `Windows`).            |
| `--dist`          |                | Specify the distribution (e.g., `Ubuntu Server`).               |
| `--version`       |                | Specify the version of the distribution.                        |
| `--edition`       |                | Specify the edition if applicable (e.g., `Standard`, or `All`). |
| `--auto-continue` |                | Automatically continue without user prompts.                    |

The script uses colours only on a terminal. Set the `NO_COLOR` environment variable to turn them off.

## Build Directly with Packer

You can also start a build based on a specific source for some of the virtual machine images.

For example, if you simply want to build only Microsoft Windows Server 2022 Standard Core, run the
following:

Initialize the plugins:

```shell
packer init builds/windows/server/2022/.
```

Build the specific machine image:

```shell
packer build -force on-error=ask \
    --only vsphere-iso.windows-server-standard-core \
    -var-file="config/build.pkrvars.hcl" \
    -var-file="config/common.pkrvars.hcl" \
    -var-file="config/vsphere.pkrvars.hcl" \
    builds/windows/server/2022
```

The builds find the `ansible`, `scripts`, `manifests`, and `artifacts` directories from their own
directory, so you can run Packer from any directory. Give the paths of the build and the variable files
from that directory.

Packer doesn't read Git, so the `{branch}`, `{commit}`, and `{tag}` tokens of the template name are a
timestamp. To set them as `build.sh` does, add the following before `packer build`:

```shell
export PKR_VAR_build_branch=$(git symbolic-ref --short -q HEAD)
export PKR_VAR_build_commit=$(git rev-parse --short HEAD)
export PKR_VAR_build_tag=$(git describe --tags --always)
```

Refer to [Template Names](configure.md#template-names).

## Build with Environmental Variables

Use environment variables instead of providing sensitive credentials in clear-text files.

Packer uses an environment variable only when the variable files don't set the same variable: a value
in a variable file takes precedence over an environment variable. To use an environment variable,
remove or comment out the variable in the configuration files. For more information, refer to
[Variable Definition Precedence][packer-variable-precedence] in the Packer documentation.

You can add the environmental variables using the `set-envvars.sh` script.

```shell
. ./set-envvars.sh
```

???+ tip "Tip"

    You must run the script as source or the shorthand "`.`" from Bash or Zsh.

- Press Enter to accept the value shown in brackets.
- Leave other prompts blank to use the value from the configuration files.
- The script prompts again when a value is not valid, such as a port outside `1`–`65535`.
- The static IP, proxy, Red Hat Subscription Manager, and SUSE Customer Center sections are only
  prompted for when you choose to configure them. Otherwise, their variables are cleared.
- The proxy prompts cover the SOCKS proxy Packer uses to reach the guest and the HTTP proxy the
  guest uses for package downloads and updates. The HTTP proxy lasts only for the build.
- Variables are only changed after every prompt is answered.
- Secrets are masked when you display the environment variables.

---

???+ note "Content Library"

    By default, the machine image artifacts are transferred to a [vSphere Content Library][vsphere-content-library]
    as an OVF template and the temporary machine image is destroyed. [^1]

    If an item of the same name exists in the target content library, Packer will update the
    existing item with the new version of OVF template.

???+ note "Microsoft Windows 11"

    Microsoft Windows 11 requires a virtual Trusted Platform Module (vTPM). Refer to the VMware
    vSphere product documentation for requirements and prerequisites.

    A virtual machine with a vTPM can't be imported to a content library as an OVF template or
    exported as OVF. When `common_content_library_ovf` or `common_ovf_export_enabled` is `true`, the
    build removes the vTPM after the virtual machine shuts down. Add a vTPM back to virtual machines
    deployed from the OVF template to run Windows 11. To keep the vTPM, set
    `common_content_library_ovf = false` to import a VM template instead, or set
    `vm_remove_vtpm = false` to keep it in every case.

???+ note "Microsoft Windows Guest Customization"

    The Windows machine images aren't generalized with Sysprep. Deploy virtual machines from them
    with a guest customization specification, such as the `windows_options` of the Terraform
    examples, which runs Sysprep on each virtual machine and gives it a new security identifier
    (SID) and computer name. Microsoft doesn't support copies of a Windows installation that
    weren't generalized, and they share the identifiers that Key Management Service (KMS)
    activation, Windows Server Update Services (WSUS), and management agents use.

    To use the images without guest customization, for example as exported OVF templates, set
    `vm_sysprep = true` in the build's configuration file. The build then ends with Sysprep, which
    generalizes Windows and shuts it down. Each virtual machine gets a new SID and computer name at its
    first boot, and keeps the accounts from the build. Windows Server with the Desktop Experience asks
    for the administrator password at its first boot. Don't deploy these images with a guest
    customization specification.

[//]: Links
[packer-variable-precedence]: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/variables#variable-definition-precedence
