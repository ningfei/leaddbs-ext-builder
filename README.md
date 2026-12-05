# leaddbs-ext-builder

GitHub Actions workflows for building static, cross-platform external binaries (`glnxa64`, `maca64`, `maci64`, `exe`) for [Lead-DBS](https://github.com/netstim/leaddbs).

## Workflows

All workflows are triggered manually via `workflow_dispatch` and update a rolling GitHub Release per tool:

| Tool | Workflow | Default Upstream Ref | Release Tag | Asset |
| :--- | :--- | :--- | :--- | :--- |
| `dcm2niix` | [build-dcm2niix.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-dcm2niix.yml) | [rordenlab/dcm2niix@development](https://github.com/rordenlab/dcm2niix/tree/development) | [dcm2niix](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/dcm2niix) | [dcm2niix.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/dcm2niix/dcm2niix.zip) |
| `ANTs` | [build-ants.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-ants.yml) | [ANTsX/ANTs@main](https://github.com/ANTsX/ANTs/tree/main) | [ANTs](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/ANTs) | [ANTs.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/ANTs/ANTs.zip) |
| `dsistudio-sdk` | [build-dsistudio-sdk.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-dsistudio-sdk.yml) | Qt 6.8.3 / HDF5 1.14.6 / MATIO 1.5.30 / OpenBLAS 0.3.34 | [dsistudio-sdk](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/dsistudio-sdk) | `sdk-{macos-universal.tar.zst,linux-x64.tar.zst,windows-x64.7z}` |
| `TinyFSL` | [build-tinyfsl.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-tinyfsl.yml) | [frankyeh/TinyFSL@main](https://github.com/frankyeh/TinyFSL/tree/main) + [frankyeh/TIPL@master](https://github.com/frankyeh/TIPL/tree/master) | [tinyfsl](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/tinyfsl) | [tinyfsl.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/tinyfsl/tinyfsl.zip) |
| `DSI-Studio Data` | [build-dsistudio-data.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-dsistudio-data.yml) | `data-others/{atlas,tract,unet}` + `frankyeh/DSI-Studio-AI` | [dsistudio-data](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/dsistudio-data) | [dsistudio-data.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/dsistudio-data/dsistudio-data.zip) |
| `DSI-Studio` | [build-dsistudio.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-dsistudio.yml) | [frankyeh/DSI-Studio@master](https://github.com/frankyeh/DSI-Studio/tree/master) + [frankyeh/TIPL@master](https://github.com/frankyeh/TIPL/tree/master) | [dsistudio](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/dsistudio) | [dsistudio.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/dsistudio/dsistudio.zip) |

### DSI-Studio / TinyFSL Build Order & Patch Maintenance

All builds pull directly from upstream (`frankyeh/*`) and apply 3-way Git patches stored in `patches/{tipl,dsistudio}/` (no fork maintenance needed).

1. **First-time setup** (or when bumping Qt/HDF5/MATIO/OpenBLAS): run `Build DSI-Studio Static SDK` (`build-dsistudio-sdk.yml`).
2. **Optional standalone components**:
   - Run `Build TinyFSL` (`build-tinyfsl.yml`, `enable_cuda` defaults to `false`).
   - Run `Package DSI-Studio Data` (`build-dsistudio-data.yml`) to package `atlas/`, `tract/`, `unet/`, and `ai/`.
3. **Build DSI-Studio** (`build-dsistudio.yml`):
   - `enable_cuda` (default `false`): compile static CUDA 12.6 GPU support on Linux x64 and Windows x64.
   - `bundle_tinyfsl` (default `false`): bundle `tinyfsl.zip` into `plugin/`.
   - `bundle_data` (default `false`): bundle `dsistudio-data.zip` (`atlas/`, `tract/`, `unet/`, `ai/`).
4. **Updating patches if upstream ever conflicts**:
   ```bash
   ./scripts/update-patches.sh            # 3-way apply onto latest upstream
   ./scripts/update-patches.sh --export   # re-export sanitized --full-index patches
   ```

## Sync to Lead-DBS

```bash
# dcm2niix
gh release download dcm2niix -R ningfei/leaddbs-ext-builder -p dcm2niix.zip -D /tmp --clobber
unzip -o /tmp/dcm2niix.zip -d /path/to/leaddbs/ext_libs/dcm2nii/

# ANTs
gh release download ANTs -R ningfei/leaddbs-ext-builder -p ANTs.zip -D /tmp --clobber
unzip -o /tmp/ANTs.zip -d /path/to/leaddbs/ext_libs/ANTs/

# DSI-Studio (plus standalone TinyFSL plugin if not bundled)
gh release download dsistudio -R ningfei/leaddbs-ext-builder -p dsistudio.zip -D /tmp --clobber
unzip -o /tmp/dsistudio.zip -d /path/to/leaddbs/ext_libs/dsi_studio/
```
