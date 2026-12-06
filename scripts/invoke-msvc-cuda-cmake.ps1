param(
    [Parameter(Mandatory = $true)]
    [string]$SourceDir,

    [Parameter(Mandatory = $true)]
    [string]$BuildDir,

    [string]$CudaRoot = "C:/Program Files/NVIDIA GPU Computing Toolkit/CUDA/v12.6",

    [string[]]$CmakeArgs = @()
)

$ErrorActionPreference = "Stop"

& "$CudaRoot\bin\nvcc.exe" --version
if ($LASTEXITCODE -ne 0) {
    throw "nvcc --version failed with exit code $LASTEXITCODE"
}

$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vsLatest = & $vswhere -latest -property installationPath
$vs17 = & $vswhere -version "[17.0,18.0)" -latest -property installationPath

if ($vs17 -and (Test-Path "$vs17\Common7\Tools\VsDevCmd.bat")) {
    Write-Host "Using preinstalled VS 2022 for CUDA: $vs17"
    $vsCudaCmd = "`"$vs17\Common7\Tools\VsDevCmd.bat`" -arch=x64 -host_arch=x64"
} else {
    Write-Host "Installing CUDA-compatible MSVC 14.39 toolset into $vsLatest..."
    $installer = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vs_installer.exe"
    $proc = Start-Process -FilePath $installer `
        -ArgumentList "modify --installPath `"$vsLatest`" --add Microsoft.VisualStudio.Component.VC.14.39.17.9.x86.x64 --quiet --norestart --nocache" `
        -Wait -PassThru
    if ($proc.ExitCode -ne 0) {
        throw "vs_installer failed with code $($proc.ExitCode)"
    }
    $vsCudaCmd = "`"$vsLatest\Common7\Tools\VsDevCmd.bat`" -arch=x64 -host_arch=x64 -vcvars_ver=14.39"
}

$ninjaDir = Split-Path (Get-Command ninja).Source -Parent
$cmakeDir = Split-Path (Get-Command cmake).Source -Parent
$cudaBinWin = ($CudaRoot -replace '/', '\') + '\bin'
$srcPosix = $SourceDir -replace '\\', '/'
$bldPosix = $BuildDir -replace '\\', '/'
$cudaPosix = $CudaRoot -replace '\\', '/'

$quotedExtra = ($CmakeArgs | ForEach-Object { "`"$_`"" }) -join ' '

$batLines = @(
    '@echo off',
    'set "INCLUDE="',
    'set "LIB="',
    'set "LIBPATH="',
    'set "VSCMD_VER="',
    'set "VSINSTALLDIR="',
    'set "VCINSTALLDIR="',
    'set "VCToolsInstallDir="',
    'set "VCToolsVersion="',
    "set `"PATH=C:\Windows\system32;C:\Windows;C:\Windows\System32\Wbem;$cmakeDir;$ninjaDir`"",
    "call $vsCudaCmd",
    'if errorlevel 1 exit /b 1',
    "set `"PATH=$cudaBinWin;%PATH%`"",
    'set "NVCC_PREPEND_FLAGS=--use-local-env -allow-unsupported-compiler"',
    'where cl',
    "cmake -GNinja -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=cl -DCMAKE_CXX_COMPILER=cl -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded `"-DCUDAToolkit_ROOT=$cudaPosix`" `"-DCMAKE_CUDA_FLAGS=--use-local-env -allow-unsupported-compiler -D_ALLOW_COMPILER_AND_STL_VERSION_MISMATCH`" $quotedExtra -S `"$srcPosix`" -B `"$bldPosix`"",
    'if errorlevel 1 exit /b 1',
    "cmake --build `"$bldPosix`" --config Release --parallel",
    'if errorlevel 1 exit /b 1'
)

$batPath = Join-Path ([IO.Path]::GetTempPath()) ("build_cuda_" + [Guid]::NewGuid().ToString("N") + ".bat")
try {
    [IO.File]::WriteAllText($batPath, ($batLines -join "`r`n"))
    & cmd.exe /c $batPath
    if ($LASTEXITCODE -ne 0) {
        throw "CUDA CMake build failed with exit code $LASTEXITCODE"
    }
} finally {
    Remove-Item $batPath -Force -ErrorAction SilentlyContinue
}
