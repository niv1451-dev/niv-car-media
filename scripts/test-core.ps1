<#
.SYNOPSIS
  Runs the NIV CAR MEDIA core tests on Windows.

.DESCRIPTION
  Option A (recommended): inside WSL Ubuntu with the Swift Linux toolchain, run scripts/test-core.sh.
  Option B: native Swift for Windows (https://www.swift.org/install/windows/), which needs
  Visual Studio Build Tools. This script uses option B when `swift` is on PATH.
#>
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot

if (-not (Get-Command swift -ErrorAction SilentlyContinue)) {
    Write-Host "Swift is not installed on Windows."
    Write-Host "Install it from https://www.swift.org/install/windows/ or run scripts/test-core.sh inside WSL."
    exit 1
}

swift test --package-path (Join-Path $repo 'Packages\NivCarMediaCore')
exit $LASTEXITCODE
