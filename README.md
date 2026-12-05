# leaddbs-ext-builder

GitHub Actions workflows for building static, cross-platform external binaries (`glnxa64`, `maca64`, `maci64`, `exe`) for [Lead-DBS](https://github.com/netstim/leaddbs).

## Workflows

All workflows are triggered manually via `workflow_dispatch` and update a rolling GitHub Release per tool:

| Tool | Workflow | Default Upstream Ref | Release Tag | Asset |
| :--- | :--- | :--- | :--- | :--- |
| `dcm2niix` | [build-dcm2niix.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-dcm2niix.yml) | [rordenlab/dcm2niix@development](https://github.com/rordenlab/dcm2niix/tree/development) | [dcm2niix](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/dcm2niix) | [dcm2niix.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/dcm2niix/dcm2niix.zip) |
| `ANTs` | [build-ants.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-ants.yml) | [ANTsX/ANTs@main](https://github.com/ANTsX/ANTs/tree/main) | [ANTs](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/ANTs) | [ANTs.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/ANTs/ANTs.zip) |

## Sync to Lead-DBS

```bash
# dcm2niix
gh release download dcm2niix -R ningfei/leaddbs-ext-builder -p dcm2niix.zip -D /tmp --clobber
unzip -o /tmp/dcm2niix.zip -d /path/to/leaddbs/ext_libs/dcm2nii/

# ANTs
gh release download ANTs -R ningfei/leaddbs-ext-builder -p ANTs.zip -D /tmp --clobber
unzip -o /tmp/ANTs.zip -d /path/to/leaddbs/ext_libs/ANTs/
```
