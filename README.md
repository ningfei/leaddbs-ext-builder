# leaddbs-ext-builder

GitHub Actions workflows for building static, cross-platform external binaries (`glnxa64`, `maca64`, `maci64`, `exe`) for [Lead-DBS](https://github.com/netstim/leaddbs).

## Workflows

All workflows are triggered manually via `workflow_dispatch` and update a rolling GitHub Release per tool:

| Tool | Workflow | Default Upstream Ref | Release Tag | Asset |
| :--- | :--- | :--- | :--- | :--- |
| `dcm2niix` | `.github/workflows/build-dcm2niix.yml` | `rordenlab/dcm2niix@development` | `dcm2niix` | `dcm2niix.zip` |
| `ANTs` | `.github/workflows/build-ants.yml` | `ANTsX/ANTs@main` | `ANTs` | `ANTs.zip` |

## Sync to Lead-DBS

```bash
# dcm2niix
gh release download dcm2niix -R ningfei/leaddbs-ext-builder -p dcm2niix.zip -D /tmp --clobber
unzip -o /tmp/dcm2niix.zip -d /path/to/leaddbs/ext_libs/dcm2nii/

# ANTs
gh release download ANTs -R ningfei/leaddbs-ext-builder -p ANTs.zip -D /tmp --clobber
unzip -o /tmp/ANTs.zip -d /path/to/leaddbs/ext_libs/ANTs/
```
