---
icon: octicons/gift-24
---

# Get the Project

You can choose between two options to get the source code:

1. Download the latest release from GitHub.
2. Clone the repository from GitHub.

=== ":octicons-download-24: &nbsp; Download the Latest Release"

      ```shell
      TAG_NAME=$(curl -s https://api.github.com/repos/vmware/packer-examples-for-vsphere/releases | jq  -r '.[0].tag_name')
      TARBALL_URL=$(curl -s https://api.github.com/repos/vmware/packer-examples-for-vsphere/releases | jq  -r '.[0].tarball_url')

      mkdir packer-examples-for-vsphere
      cd packer-examples-for-vsphere
      curl -sL $TARBALL_URL | tar xvfz - --strip-components 1
      git init -b main
      git add .
      git commit -m "chore: initial commit"
      git tag "$TAG_NAME"
      git switch -c $TAG_NAME HEAD
      ```

=== ":octicons-repo-clone-24: &nbsp; Clone the Repository"

      ```shell
      TAG_NAME=$(curl -s https://api.github.com/repos/vmware/packer-examples-for-vsphere/releases | jq -r '.[0].tag_name')

      BRANCH_NAME="${TAG_NAME//\//-}"

      git clone https://github.com/vmware/packer-examples-for-vsphere.git
      cd packer-examples-for-vsphere

      if git switch -c "$BRANCH_NAME" "$TAG_NAME"; then
            echo "Switched to new branch: $BRANCH_NAME"
      else
            echo "Failed to switch to branch: $BRANCH_NAME"
            exit 1
      fi
      ```

???+ tip "Prerelease Updates"
      :octicons-beaker-16: &nbsp; You may also clone the `develop` branch for the latest prerelease updates.

      :octicons-bug-16: &nbsp; There could be bugs or breaking changes in flight.

???+ note "Template Names"
      :octicons-git-branch-16: &nbsp; `build.sh` reads the commit, branch, and tag from Git for the
      template notes and the name tokens. The default name has no version. To name the templates
      after the release, end `vm_name_pattern` with `{tag}`.
      Refer to [Template Names](configure.md#template-names).

## Project Structure

The directory structure of the project.

| Directory       | Description                                                                                 |
| :---            | :---                                                                                        |
| **`ansible`**   | Contains the Ansible roles to prepare Linux machine image builds.                           |
| **`artifacts`** | Contains the OVF artifacts exported by the builds, if enabled.                              |
| **`builds`**    | Contains the templates, variables, and configuration files for the machine image builds.    |
| **`manifests`** | Manifests created after the completion of the machine image builds.                         |
| **`scripts`**   | Contains the scripts to initialize and prepare Windows machine image builds.                |
| **`terraform`** | Contains Terraform modules, and examples to create a custom role and deploy machine images. |

???+ warning "Forking the Project"
      When forking the project for upstream contribution, please be mindful not to make changes that
      may expose your sensitive information, such as passwords, keys, certificates, etc.
