param(
    [Parameter(Mandatory = $true)]
    [string]$Binary
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $Binary)) {
    Write-Error "Binary not found: $Binary"
    exit 1
}

Write-Host "=== Checking Windows binary: $Binary ==="

$dumpbinOutput = & dumpbin /dependents $Binary 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host ($dumpbinOutput -join "`n")
    Write-Error "dumpbin failed for $Binary"
    exit 1
}

$dlls = @()
$inSection = $false
foreach ($line in $dumpbinOutput) {
    if ($line -match 'Image has the following dependencies:') {
        $inSection = $true
        continue
    }
    if ($inSection) {
        if ($line -match '^\s*Summary\s*$') {
            break
        }
        if ($line -match '^\s*([A-Za-z0-9._-]+\.dll)\s*$') {
            $dlls += $Matches[1]
        }
    }
}

Write-Host "Dependent DLLs: $($dlls -join ', ')"

$forbiddenPatterns = @(
    '^VCRUNTIME.*\.dll$',
    '^MSVCP.*\.dll$',
    '^MSVCR.*\.dll$',
    '^UCRTBASE.*\.dll$',
    '^API-MS-WIN-CRT-.*\.dll$',
    '^LIBSTDC\+\+.*\.dll$',
    '^LIBGCC.*\.dll$',
    '^LIBWINPTHREAD.*\.dll$',
    '^Qt6.*\.dll$',
    '^hdf5.*\.dll$',
    '^matio.*\.dll$',
    '^libmatio.*\.dll$',
    '^zlib.*\.dll$',
    '^szip.*\.dll$',
    '^aec.*\.dll$',
    '^openblas.*\.dll$',
    '^cudart64_.*\.dll$'
)

$badDlls = @()
foreach ($dll in $dlls) {
    foreach ($pat in $forbiddenPatterns) {
        if ($dll -imatch $pat) {
            $badDlls += $dll
        }
    }
}

if ($badDlls.Count -gt 0) {
    Write-Error "Disallowed runtime DLL dependencies found in ${Binary}: $($badDlls -join ', ')"
    exit 1
}

Write-Host "OK: $Binary passed Windows static CRT dependency check."
