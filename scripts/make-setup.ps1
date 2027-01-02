# Builds dist\AuroraHub-Setup.exe for Aurora Hub.
#
#   AuroraHub-Setup.exe = [ aurora_setup_stub.exe ][ payload.zip ][ "AURHSET1" ][ uint64 LE zip size ]
#
# Steps:
#   1. stage a clean copy of the deployed app (build\ -> dist\payload\app, without build-system files)
#   2. compress it to dist\payload.zip with the folder `app/` as archive root
#   3. append the zip to the stub exe and write the 16-byte footer
#
# Usage (from the repository root, after building and running windeployqt):
#   pwsh -File scripts/make-setup.ps1
#   pwsh -File scripts/make-setup.ps1 -BuildDir build -OutDir dist [-SkipZipTest] [-StageOnly]
param(
    [string]$BuildDir = 'build',
    [string]$StubExe = '',
    [string]$OutDir = 'dist',
    [switch]$SkipZipTest,
    [switch]$StageOnly
)

$ErrorActionPreference = 'Stop'

function Resolve-FromRoot {
    param([string]$Root, [string]$Path)
    if ([System.IO.Path]::IsPathRooted($Path)) { return [System.IO.Path]::GetFullPath($Path) }
    return [System.IO.Path]::GetFullPath((Join-Path $Root $Path))
}

$root = Split-Path -Parent $PSScriptRoot
$buildPath = Resolve-FromRoot $root $BuildDir
$outPath = Resolve-FromRoot $root $OutDir
if ($StubExe -eq '') {
    $stubPath = Join-Path $buildPath 'aurora_setup_stub.exe'
} else {
    $stubPath = Resolve-FromRoot $root $StubExe
}
$onWindows = ($env:OS -eq 'Windows_NT')

Write-Host "Aurora Hub setup builder"
Write-Host "  build dir : $buildPath"
Write-Host "  stub      : $stubPath"
Write-Host "  out dir   : $outPath"

# ——— Checks ————————————————————————————————————————————————————————————————
$builtExe = Join-Path $buildPath 'aurora_hub.exe'
if (-not (Test-Path -LiteralPath $builtExe)) { throw "Missing $builtExe. Build the app first." }
if (-not $StageOnly -and -not (Test-Path -LiteralPath $stubPath)) {
    throw "Missing $stubPath. Build the aurora_setup_stub target first."
}

# ——— 1. Stage a clean app folder ——————————————————————————————————————————
$payloadRoot = Join-Path $outPath 'payload'
$appDir = Join-Path $payloadRoot 'app'
if (Test-Path -LiteralPath $payloadRoot) { Remove-Item -LiteralPath $payloadRoot -Recurse -Force }
New-Item -ItemType Directory -Force -Path $appDir | Out-Null

$excludeDirs = @('CMakeFiles', '.qt', '.rcc', '.qsb', 'aurora_hub_autogen', 'aurora_setup_stub_autogen', 'meta_types', 'Testing', 'qmltypes')
$excludeFiles = @(
    'CMakeCache.txt', 'build.ninja', 'rules.ninja', 'cmake_install.cmake', 'InstallScripts.json',
    '.ninja_deps', '.ninja_log', 'aurora_hub_qmltyperegistrations.cpp', 'aurora_setup_stub.exe'
)
$excludePatterns = @('*.pdb', '*.lib', '*.exp', '*.ilk', '*.obj', '*.aotstats', '*.qmltypes')

$copiedCount = 0
$skipped = New-Object System.Collections.Generic.List[string]
foreach ($item in (Get-ChildItem -LiteralPath $buildPath -Force)) {
    $name = $item.Name
    if ($item.PSIsContainer) {
        $skip = $false
        foreach ($d in $excludeDirs) { if ($name -ieq $d) { $skip = $true } }
        if ($skip) { $skipped.Add($name + '/'); continue }
    } else {
        $skip = $false
        foreach ($f in $excludeFiles) { if ($name -ieq $f) { $skip = $true } }
        foreach ($p in $excludePatterns) { if ($name -like $p) { $skip = $true } }
        if ($skip) { continue }
    }
    Copy-Item -LiteralPath $item.FullName -Destination (Join-Path $appDir $name) -Recurse -Force
    $copiedCount += 1
}

$stagedExe = Join-Path $appDir 'aurora_hub.exe'
if (-not (Test-Path -LiteralPath $stagedExe)) { throw "Staging failed: $stagedExe is missing." }
if ($onWindows -and -not (Test-Path -LiteralPath (Join-Path $appDir 'Qt6Core.dll'))) {
    throw "Staging failed: Qt6Core.dll is missing. Run windeployqt on the build folder before make-setup."
}

$stagedBytes = (Get-ChildItem -LiteralPath $appDir -Recurse -File -Force | Measure-Object -Property Length -Sum).Sum
$stagedMb = [Math]::Round($stagedBytes / 1MB, 1)
Write-Host "Staged $copiedCount entries into $appDir ($stagedMb MB). Skipped dirs: $($skipped -join ', ')"

if ($StageOnly) {
    Write-Host "StageOnly: stopping after staging."
    exit 0
}

# ——— 2. Zip the payload (archive root = app/) ——————————————————————————————
$zipPath = Join-Path $payloadRoot 'payload.zip'
Write-Host "Compressing payload..."
Compress-Archive -LiteralPath $appDir -DestinationPath $zipPath -CompressionLevel Optimal -Force
if (-not (Test-Path -LiteralPath $zipPath)) { throw "Compress-Archive did not produce $zipPath." }
$zipLen = (Get-Item -LiteralPath $zipPath).Length

if (-not $SkipZipTest) {
    try { Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue } catch { }
    $zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
    try {
        $entryNames = New-Object System.Collections.Generic.List[string]
        foreach ($entry in $zip.Entries) { $entryNames.Add($entry.FullName.Replace('\', '/')) }
        if ($entryNames.Count -eq 0) { throw "payload.zip is empty." }
        $hasExe = $false
        $badRoot = $false
        foreach ($n in $entryNames) {
            if (-not ($n -eq 'app/' -or $n -like 'app/*')) { $badRoot = $true }
            if ($n -ieq 'app/aurora_hub.exe') { $hasExe = $true }
        }
        if ($badRoot) { throw "payload.zip has entries outside the app/ root folder." }
        if (-not $hasExe) { throw "payload.zip does not contain app/aurora_hub.exe." }
        Write-Host "Zip verified: $($entryNames.Count) entries, root app/."
    } finally {
        $zip.Dispose()
    }
}

# ——— 3. Compose AuroraHub-Setup.exe ————————————————————————————————————————
if (-not (Test-Path -LiteralPath $outPath)) { New-Item -ItemType Directory -Force -Path $outPath | Out-Null }
$setupPath = Join-Path $outPath 'AuroraHub-Setup.exe'
Copy-Item -LiteralPath $stubPath -Destination $setupPath -Force

$zipStream = [System.IO.File]::OpenRead($zipPath)
try {
    $output = [System.IO.File]::Open($setupPath, [System.IO.FileMode]::Append, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
    try {
        $zipStream.CopyTo($output, 1048576)
        $magicBytes = [System.Text.Encoding]::ASCII.GetBytes('AURHSET1')
        $output.Write($magicBytes, 0, $magicBytes.Length)
        $sizeBytes = [System.BitConverter]::GetBytes([uint64]$zipLen)
        if (-not [System.BitConverter]::IsLittleEndian) { [Array]::Reverse($sizeBytes) }
        $output.Write($sizeBytes, 0, $sizeBytes.Length)
        $output.Flush()
    } finally {
        $output.Dispose()
    }
} finally {
    $zipStream.Dispose()
}

# ——— Verify the footer we just wrote ————————————————————————————————————————
$setupLen = (Get-Item -LiteralPath $setupPath).Length
$check = [System.IO.File]::OpenRead($setupPath)
try {
    $null = $check.Seek(-16, [System.IO.SeekOrigin]::End)
    $footer = New-Object byte[] 16
    $read = $check.Read($footer, 0, 16)
    if ($read -ne 16) { throw "Footer check failed: short read." }
    $magicCheck = [System.Text.Encoding]::ASCII.GetString($footer, 0, 8)
    if ($magicCheck -ne 'AURHSET1') { throw "Footer check failed: bad magic." }
    $sizeCheck = [System.BitConverter]::ToUInt64($footer, 8)
    if ([uint64]$sizeCheck -ne [uint64]$zipLen) { throw "Footer check failed: zip length mismatch." }
} finally {
    $check.Dispose()
}

$setupMb = [Math]::Round($setupLen / 1MB, 1)
$zipMb = [Math]::Round($zipLen / 1MB, 1)
$hash = (Get-FileHash -LiteralPath $setupPath -Algorithm SHA256).Hash
Write-Host "Built $setupPath"
Write-Host "  payload.zip : $zipMb MB"
Write-Host "  setup exe   : $setupMb MB"
Write-Host "  sha256      : $hash"
