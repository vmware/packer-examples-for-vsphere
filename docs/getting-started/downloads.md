---
icon: octicons/download-16
---

# Guest Operating Systems

Download the guest operating system ISOs using the download script (`./download.sh`) or directly from the publisher.

::spantable::
| Operating System                                            | Version   | Automated Download                                                    |
| :---                                                        | :---      | :---                                                                  |
| :simple-broadcom: Photon OS @span                           | 5.0       | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 4.0       | :octicons-check-circle-16:{ .green }                                  |
| :fontawesome-brands-debian: Debian @span                    | 13        | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 12        | :octicons-check-circle-16:{ .green }                                  |
| :fontawesome-brands-ubuntu: Ubuntu Server @span             | 26.04     | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 24.04     | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 22.04     | :octicons-check-circle-16:{ .green }                                  |
| :fontawesome-brands-redhat: Red Hat Enterprise Linux @span  | 10        | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 9         | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 8         | :octicons-check-circle-16:{ .green }                                  |
| :simple-almalinux: AlmaLinux OS @span                       | 10        | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 9         | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 8         | :octicons-check-circle-16:{ .green }                                  |
| :simple-rockylinux: Rocky Linux @span                       | 10        | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 9         | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 8         | :octicons-check-circle-16:{ .green }                                  |
| :fontawesome-brands-linux: Oracle Linux @span               | 10        | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 9         | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 8         | :octicons-check-circle-16:{ .green }                                  |
| :fontawesome-brands-centos: CentOS @span                    | 10 Stream | :octicons-check-circle-16:{ .green }                                  |
|                                                             | 9 Stream  | :octicons-check-circle-16:{ .green }                                  |
| :fontawesome-brands-fedora: Fedora Server* @span            | 45        | :octicons-check-circle-16:{ .green }                                  |
| :fontawesome-brands-suse: SUSE Linux Enterprise @span       | 16        | :octicons-x-circle-16:{ .red }                                        |
|                                                             | 15        | :octicons-x-circle-16:{ .red }                                        |
| :fontawesome-brands-windows: Microsoft Windows Server @span | 2025      | :octicons-check-circle-16:{ .green } &nbsp; Windows Evaluation Center |
|                                                             | 2022      | :octicons-check-circle-16:{ .green } &nbsp; Windows Evaluation Center |
|                                                             | 2019      | :octicons-check-circle-16:{ .green } &nbsp; Windows Evaluation Center |
| :fontawesome-brands-windows: Microsoft Windows @span        | 11        | :octicons-check-circle-16:{ .green } &nbsp; Windows Evaluation Center |
::end-spantable::

## Using the Download Script

1. Start a download by running the download script (`./download.sh`).

      ```shell
      ./download.sh
      ```

       The downloads are supported by a JSON configuration file (`project.json`) that includes the details for each guest operating system.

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
      2: CentOS Stream
      3: Debian
      4: Fedora Server
      5: Oracle Linux
      6: Photon OS
      7: Red Hat Enterprise Linux
      8: Rocky Linux
      9: SUSE Linux Enterprise Server
      10: Ubuntu Server

      Enter b to go back, or q to quit.
      ```

4. Select a version.

      ```shell
      Select a version:

      1: Ubuntu Server 26.04
      2: Ubuntu Server 24.04
      3: Ubuntu Server 22.04

      Enter b to go back, or q to quit.

      Select a version: 1
      ```

5. The download will start.

      ```shell
      Downloading: ubuntu-26.04.1-live-server-amd64.iso => iso/linux/ubuntu/26-04-lts/amd64.

        % Total    % Received % Xferd  Average Speed   Time    Time     Time  Current
                                       Dload  Upload   Total   Spent    Left  Speed
      100 2627M  100 2627M    0     0  20.4M      0  0:02:08  0:02:08 --:--:-- 19.7M
        % Total    % Received % Xferd  Average Speed   Time    Time     Time  Current
                                       Dload  Upload   Total   Spent    Left  Speed
      100   299  100   299    0     0    535      0 --:--:-- --:--:-- --:--:--   535

      Verifying: sha256 checksum for ubuntu-26.04.1-live-server-amd64.iso.
      Verification of checksum successful for ubuntu-26.04.1-live-server-amd64.iso.
              - Expected: cc8a95cde20f6ced61a322420de00f10cc3c90ced545daa46cb9c1a117f1d927
              - Actual:   cc8a95cde20f6ced61a322420de00f10cc3c90ced545daa46cb9c1a117f1d927

      Would you like to (c)ontinue or (q)uit?
      ```

### Demo

![](../assets/images/download.gif)

## Download Script Options

You can use the following options with the script.

| Option            | Short Form | Description                                                               |
| ----------------- | ---------- | ------------------------------------------------------------------------- |
| `--help`          | `-h`, `-H` | Display the help message.                                                 |
| `--deps`          | `-d`, `-D` | Check the required dependencies.                                          |
| `--json`          | `-j`, `-J` | Specify the project file. Defaults to `project.json` next to this script. |
| `--os`            |            | Specify the guest operating system (e.g., `Linux`, `Windows`).            |
| `--dist`          |            | Specify the distribution (e.g., `Ubuntu Server`, `Windows Server`).       |
| `--version`       |            | Specify the version (e.g., `24.04`, `2025`).                              |
| `--arch`          |            | Specify the architecture (e.g., `amd64`).                                 |
| `--auto-continue` |            | Download without prompts.                                                 |

Each of `--os`, `--dist`, `--version`, and `--arch` skips its menu, and the menus are shown for the
others. The values are the names that the menus show.

The script saves each ISO to `iso/<family>/<os>/<version>/<architecture>/`, the same path as the
build directory under `builds/`, for example `iso/linux/rocky/10/amd64/` for `builds/linux/rocky/10`.
With `rename_iso` set to `true` in `project.json`, the file is renamed the same way, for example
`linux-rocky-10-amd64.iso`.

With `--auto-continue`, the script downloads one ISO without prompts, and replaces an existing ISO
that doesn't match its checksum. It requires `--os`, `--dist`, and `--version`, and `--arch` when a
version has more than one architecture. It exits with status 0 when the ISO is downloaded and
verified, 1 when the download or the verification fails, and 2 when an option is missing or not
supported.

```shell
./download.sh --os Linux --dist "Ubuntu Server" --version 26.04 --auto-continue
```

Red Hat Enterprise Linux is downloaded with the Red Hat Subscription Manager API. The script prompts
for your offline token, or reads it from the `rhsm_offline_token` environment variable, which
`--auto-continue` requires.

Set the `NO_COLOR` environment variable to turn off the colours.

## Upload ISOs

The project allows the use of a datastore or a content library to store your guest
operating system [ISO][iso] files. The content library is disabled by default.

Upload the ISO files to the datastore with the same layout that the download script uses:
`<root>/<family>/<os>/<version>/amd64/`, for example `iso/linux/rocky/10/amd64/`. Each build finds
its ISO there from its build directory, so only the root and the filename are set.

=== ":material-database: &nbsp; Datastore (Default)"

    ```hcl title="config/common.pkrvars.hcl"
    common_iso_datastore               = "sfo-w01-cl01-ds-nfs01"
    common_iso_datastore_root          = "iso"
    common_iso_content_library         = ""
    common_iso_content_library_enabled = false
    ```

=== ":material-library-shelves: &nbsp; Content Library"

    ```hcl title="config/common.pkrvars.hcl"
    common_iso_datastore               = ""
    common_iso_content_library         = "sfo-w01-lib01"
    common_iso_content_library_enabled = true
    ```

Update the ISO file for each guest operating system in the configuration variables. To keep an ISO
somewhere else on the datastore, set `iso_datastore_path` to its directory.

   ```hcl title="config/<build>.pkrvars.hcl"
   iso_content_library_item = "<content library item name>"
   iso_file                 = "<ISO filename>"
   ```

[//]: Links
[iso]: https://en.wikipedia.org/wiki/ISO_imageGUID-58D77EA5-50D9-4A8E-A15A-D7B3ABA11B87.html
