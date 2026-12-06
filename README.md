# leaddbs-ext-builder

GitHub Actions workflows for building static, cross-platform external binaries (`glnxa64`, `maca64`, `maci64`, `exe`) for [Lead-DBS](https://github.com/netstim/leaddbs).

## Workflows

All workflows are triggered manually via `workflow_dispatch` and update a rolling GitHub Release per tool:

| Tool | Workflow | Default Upstream Ref | Release Tag | Asset |
| :--- | :--- | :--- | :--- | :--- |
| `dcm2niix` | [build-dcm2niix.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-dcm2niix.yml) | [rordenlab/dcm2niix@development](https://github.com/rordenlab/dcm2niix/tree/development) | [dcm2niix](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/dcm2niix) | [dcm2niix.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/dcm2niix/dcm2niix.zip) |
| `ANTs` | [build-ants.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-ants.yml) | [ANTsX/ANTs@main](https://github.com/ANTsX/ANTs/tree/main) | [ANTs](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/ANTs) | [ANTs.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/ANTs/ANTs.zip) |
| `dsistudio-sdk` | [build-dsistudio-sdk.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-dsistudio-sdk.yml) | [qt/qtbase@v6.8.3](https://github.com/qt/qtbase/tree/v6.8.3) / [madler/zlib@v1.3.1](https://github.com/madler/zlib/releases/tag/v1.3.1) / [MathisRosenhauer/libaec@v1.1.8](https://github.com/MathisRosenhauer/libaec/releases/tag/v1.1.8) / [HDFGroup/hdf5@hdf5_1.14.6](https://github.com/HDFGroup/hdf5/releases/tag/hdf5_1.14.6) / [tbeu/matio@v1.5.30](https://github.com/tbeu/matio/releases/tag/v1.5.30) / [OpenMathLib/OpenBLAS@v0.3.34](https://github.com/OpenMathLib/OpenBLAS/releases/tag/v0.3.34) | [dsistudio-sdk](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/dsistudio-sdk) | [sdk-macos-universal.tar.zst](https://github.com/ningfei/leaddbs-ext-builder/releases/download/dsistudio-sdk/sdk-macos-universal.tar.zst), [sdk-linux-x64.tar.zst](https://github.com/ningfei/leaddbs-ext-builder/releases/download/dsistudio-sdk/sdk-linux-x64.tar.zst), [sdk-windows-x64.7z](https://github.com/ningfei/leaddbs-ext-builder/releases/download/dsistudio-sdk/sdk-windows-x64.7z) |
| `TinyFSL` | [build-tinyfsl.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-tinyfsl.yml) | [frankyeh/TinyFSL@main](https://github.com/frankyeh/TinyFSL/tree/main) + [frankyeh/TIPL@master](https://github.com/frankyeh/TIPL/tree/master) | [tinyfsl](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/tinyfsl) | [tinyfsl.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/tinyfsl/tinyfsl.zip), [eddy_cuda.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/tinyfsl/eddy_cuda.zip) *(optional)* |
| `DSI-Studio Data` | [build-dsistudio-data.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-dsistudio-data.yml) | [data-others/atlas@main](https://github.com/data-others/atlas/tree/main) + [data-others/tract@main](https://github.com/data-others/tract/tree/main) + [data-others/unet@main](https://github.com/data-others/unet/tree/main) + [frankyeh/DSI-Studio-AI@main](https://github.com/frankyeh/DSI-Studio-AI/tree/main) | [dsistudio-data](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/dsistudio-data) | [dsistudio-data.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/dsistudio-data/dsistudio-data.zip) |
| `DSI-Studio` | [build-dsistudio.yml](https://github.com/ningfei/leaddbs-ext-builder/actions/workflows/build-dsistudio.yml) | [frankyeh/DSI-Studio@master](https://github.com/frankyeh/DSI-Studio/tree/master) + [frankyeh/TIPL@master](https://github.com/frankyeh/TIPL/tree/master) | [dsistudio](https://github.com/ningfei/leaddbs-ext-builder/releases/tag/dsistudio) | [dsistudio.zip](https://github.com/ningfei/leaddbs-ext-builder/releases/download/dsistudio/dsistudio.zip) |

### DSI-Studio / TinyFSL Build Order & Patch Maintenance

All builds pull directly from upstream (`frankyeh/*`) and apply 3-way Git patches stored in `patches/{tipl,dsistudio}/` (no fork maintenance needed).

1. **First-time setup** (or when bumping Qt/HDF5/MATIO/OpenBLAS): run `Build DSI-Studio Static SDK` (`build-dsistudio-sdk.yml`).
2. **Optional standalone components**:
   - Run `Build TinyFSL` (`build-tinyfsl.yml`): produces CPU `tinyfsl.zip`; when `enable_cuda=true` (default `false`), also uploads `eddy_cuda.zip` separately (preserved across CPU-only rebuilds).
   - Run `Package DSI-Studio Data` (`build-dsistudio-data.yml`) to package `atlas/`, `tract/`, `unet/`, and `ai/`.
3. **Build DSI-Studio** (`build-dsistudio.yml`):
   - `enable_cuda` (default `false`): compile static CUDA 12.6 GPU support on Linux x64 and Windows x64.
   - `bundle_tinyfsl` (default `false`): bundle CPU `tinyfsl.zip` into `plugin/` (`eddy_cuda.zip` stays separate).
   - `bundle_data` (default `false`): bundle `dsistudio-data.zip` (`atlas/`, `tract/`, `unet/`, `ai/`).
4. **Updating patches if upstream ever conflicts**:
   ```bash
   ./scripts/update-patches.sh            # 3-way apply onto latest upstream
   ./scripts/update-patches.sh --export   # re-export --full-index patches
   ```

#### Patch Inventory (`patches/`)

| Target | File | Purpose |
| :--- | :--- | :--- |
| `TIPL` | `0001-Suppress-ANSI-color-codes-when-invoked-from-MATLAB.patch` | Suppress terminal ANSI escape codes when stdout is piped or called from MATLAB |
| `TIPL` | `0002-Fix-invalid-const-qualifier-on-copy-assignment-in-cu.patch` | Fix GCC 14 compilation error (`operator=() const`) in `TIPL/cu.hpp` |
| `DSI-Studio` | `0001-Use-MATIO-to-write-v7.3-MAT-tract-files.patch` | Write HDF5-backed `.mat` v7.3 tract files (>2 GB safe) via static MATIO |
| `DSI-Studio` | `0002-Support-exporting-b0-and-mask-from-src-sz-files.patch` | Support `--action=exp --export=b0,mask` on `.src.gz` / `.sz` inputs |
| `DSI-Studio` | `0003-Support-platform-suffixed-TinyFSL-plugins-eddy-fallb.patch` | Resolve `.maca64`/`.maci64`/`.glnxa64` plugins, `eddy_cuda -> eddy` fallback, and `--resample=0` no-op |
| `DSI-Studio` | `0004-Fall-back-to-CPU-when-CUDA-is-unavailable-and-suppre.patch` | Fall back to CPU instead of aborting without a GPU, and skip FSL license modal in CLI/MATLAB |
| `DSI-Studio` | `CMakeLists.txt` & `cuda/CMakeLists.txt` | Cross-platform static Qt6/MATIO/HDF5 build and isolated static CUDA 12.6 kernel library |

## Sync to Lead-DBS

```bash
# dcm2niix
gh release download dcm2niix -R ningfei/leaddbs-ext-builder -p dcm2niix.zip -D /tmp --clobber
unzip -o /tmp/dcm2niix.zip -d /path/to/leaddbs/ext_libs/dcm2nii/

# ANTs
gh release download ANTs -R ningfei/leaddbs-ext-builder -p ANTs.zip -D /tmp --clobber
unzip -o /tmp/ANTs.zip -d /path/to/leaddbs/ext_libs/ANTs/

# DSI-Studio (clean old layout first while preserving .gitignore)
DSI_DIR="/path/to/leaddbs/ext_libs/dsi_studio"
find "$DSI_DIR" -mindepth 1 ! -name '.gitignore' -exec rm -rf {} +
gh release download dsistudio -R ningfei/leaddbs-ext-builder -p dsistudio.zip -D /tmp --clobber
unzip -o /tmp/dsistudio.zip -d "$DSI_DIR"
# Optional: if tinyfsl was not bundled, or to add GPU eddy_cuda into plugin/
# gh release download tinyfsl -R ningfei/leaddbs-ext-builder -p tinyfsl.zip -D /tmp --clobber && unzip -o /tmp/tinyfsl.zip -d "$DSI_DIR/plugin"
# gh release download tinyfsl -R ningfei/leaddbs-ext-builder -p eddy_cuda.zip -D /tmp --clobber && unzip -o /tmp/eddy_cuda.zip -d "$DSI_DIR/plugin"
```
