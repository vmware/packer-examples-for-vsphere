---
icon: material/gitlab
---

# GitLab CI/CD YAML

## :material-gitlab: Generate a CI/CD YAML

`.gitlab-ci.yml` is generated from the project file (`project.json`) and the template
(`build-ci.tmpl`). It has a manual job for each enabled build, and for each Windows version a job for
all its editions and a job for each edition. Each job uses the build path, the configuration files
(`build_files`), and the `--only` filter that `build.sh` uses for the same build.

To add or remove a job, update `project.json`, then generate the file again:

1. Use the `make` command that defines the `update-gitlab-ci` target. This is the simpler option if
   your environment is already set up for it.

      ```shell
      make update-gitlab-ci
      ```

2. Or use `gomplate` directly. This requires you to specify the project file (`project.json`), the
   template file (`build-ci.tmpl`), and the output file (`.gitlab-ci.yml`).

      ```shell
      gomplate -d project=project.json -f build-ci.tmpl -o .gitlab-ci.yml
      ```

Do not edit `.gitlab-ci.yml` directly. The Validate workflow fails when it differs from the generated
file.

## :material-gitlab: Run a Build

The jobs run in the `build` stage, and only when started by hand. They do not run in merge request
pipelines. Each job reads the configuration files from `$CI_PROJECT_DIR/config`, runs `packer init`
and `packer validate`, and then runs `packer build`, with a timeout of four hours. A newer pipeline
does not stop a running job, because a stopped build leaves its virtual machine behind. Each job
keeps the Packer manifest in `manifests/` as a job artifact.

Each job sets these variables, which you can override when you run it:

| Variable     | Description                                                                          |
| ------------ | ------------------------------------------------------------------------------------ |
| `BUILD_PATH` | The build directory, for example `$CI_PROJECT_DIR/builds/linux/debian/13`.           |
| `VAR_FILES`  | The `-var-file` options for the configuration files, with the build's own file last. |
| `BUILD_ONLY` | The `--only` filter for a Windows edition. Empty for the other builds.               |

!!! note

    These variables replace `INPUT_PATH`, `BUILD_VARS`, `EXTRA_VAR_FILES`, and `SCRIPT_PATH`, which
    earlier versions of the file used.

???+ example "Example `.gitlab-ci.yml`"

    ```yaml title=".gitlab-ci.yml" linenums="1"
    --8<-- "./.gitlab-ci.yml"
    ```
