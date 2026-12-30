# Fetches the Inter 4.1 typeface into assets\fonts (TTF files are not stored in git).
# Usage: pwsh -File scripts\fetch-fonts.ps1
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$fontsDir = Join-Path $root 'assets\fonts'
$zip = Join-Path $env:RUNNER_TEMP 'Inter-4.1.zip'
$extract = Join-Path $env:RUNNER_TEMP 'inter41'

if (-not (Test-Path $env:RUNNER_TEMP)) {
    $zip = Join-Path ([System.IO.Path]::GetTempPath()) 'Inter-4.1.zip'
    $extract = Join-Path ([System.IO.Path]::GetTempPath()) 'inter41'
}

Write-Host 'Downloading Inter 4.1 from GitHub releases...'
Invoke-WebRequest -Uri 'https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip' -OutFile $zip -UseBasicParsing
Expand-Archive -Path $zip -DestinationPath $extract -Force

New-Item -ItemType Directory -Force $fontsDir | Out-Null
$ttf = Join-Path $extract 'extras\ttf'
foreach ($name in 'Inter-Regular.ttf', 'Inter-Medium.ttf', 'Inter-SemiBold.ttf', 'Inter-Bold.ttf') {
    Copy-Item (Join-Path $ttf $name) (Join-Path $fontsDir $name) -Force
}
$license = Join-Path $extract 'LICENSE.txt'
if (Test-Path $license) {
    Copy-Item $license (Join-Path $fontsDir 'Inter-LICENSE.txt') -Force
}
Get-ChildItem $fontsDir | Select-Object Name, Length
