<#
.SYNOPSIS
  NIV CAR MEDIA - Windows project preflight.
.DESCRIPTION
  Checks the project structure and asset metadata, then builds/tests the
  platform-independent Swift package when Swift is installed. It does not
  claim to build the iOS app: Xcode and the iOS Simulator require macOS.
.PARAMETER SkipSwiftTests
  Skip `swift test` (useful when only checking project files).
#>
[CmdletBinding()]
param(
    [switch]$SkipSwiftTests
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$passed = [System.Collections.Generic.List[string]]::new()
$failed = [System.Collections.Generic.List[string]]::new()
$skipped = [System.Collections.Generic.List[string]]::new()

function Pass([string]$message) {
    $passed.Add($message)
    Write-Host "[PASS] $message" -ForegroundColor Green
}
function Fail([string]$message) {
    $failed.Add($message)
    Write-Host "[FAIL] $message" -ForegroundColor Red
}
function Skip([string]$message) {
    $skipped.Add($message)
    Write-Host "[SKIP] $message" -ForegroundColor Yellow
}

Set-Location $repo
Write-Host "NIV CAR MEDIA project verification" -ForegroundColor Cyan
Write-Host "Project: $repo"
Write-Host ""

$required = @(
    'project.yml',
    'README.md',
    'CHANGELOG.md',
    'App\Application\NivCarMediaApp.swift',
    'App\Supporting\Info.plist',
    'AppUITests\NivCarMediaUITests.swift',
    'Packages\NivCarMediaCore\Package.swift',
    'scripts\ci-ios-test.sh'
)
foreach ($relative in $required) {
    if (Test-Path (Join-Path $repo $relative) -PathType Leaf) {
        Pass "Required file: $relative"
    } else {
        Fail "Missing required file: $relative"
    }
}

try {
    [xml]$plist = Get-Content (Join-Path $repo 'App\Supporting\Info.plist') -Raw
    if ($plist.plist) { Pass 'Info.plist is valid XML' } else { Fail 'Info.plist has no plist root' }
} catch {
    Fail "Info.plist parsing failed: $($_.Exception.Message)"
}

$jsonFiles = Get-ChildItem (Join-Path $repo 'App\Resources\Assets.xcassets') -Filter 'Contents.json' -Recurse -File
if ($jsonFiles.Count -eq 0) {
    Fail 'No asset catalog Contents.json files found'
} else {
    foreach ($file in $jsonFiles) {
        try {
            $asset = Get-Content $file.FullName -Raw | ConvertFrom-Json
            foreach ($image in @($asset.images)) {
                if ($image.filename) {
                    $imagePath = Join-Path $file.DirectoryName $image.filename
                    if (-not (Test-Path $imagePath -PathType Leaf)) {
                        throw "Referenced image missing: $($image.filename)"
                    }
                }
            }
            Pass "Asset metadata: $($file.FullName.Substring($repo.Length + 1))"
        } catch {
            Fail "Invalid asset metadata $($file.FullName): $($_.Exception.Message)"
        }
    }
}

$swift = Get-Command swift -ErrorAction SilentlyContinue
if (-not $swift) {
    Skip 'Swift is not installed; core build/tests were not run'
} else {
    & swift --version
    if ($LASTEXITCODE -ne 0) {
        Fail 'Swift version check failed'
    } else {
        Pass 'Swift toolchain detected'
    }

    & swift build --package-path (Join-Path $repo 'Packages\NivCarMediaCore')
    if ($LASTEXITCODE -eq 0) {
        Pass 'NivCarMediaCore build'
    } else {
        Fail "NivCarMediaCore build failed (exit $LASTEXITCODE)"
    }

    if ($SkipSwiftTests) {
        Skip 'Swift tests skipped by -SkipSwiftTests'
    } else {
        & swift test --package-path (Join-Path $repo 'Packages\NivCarMediaCore')
        if ($LASTEXITCODE -eq 0) {
            Pass 'NivCarMediaCore tests'
        } else {
            Fail "NivCarMediaCore tests failed (exit $LASTEXITCODE)"
        }
    }
}

if (Get-Command xcodebuild -ErrorAction SilentlyContinue) {
    Pass 'xcodebuild is available; run scripts/ci-ios-test.sh for the iOS simulator suite'
} else {
    Skip 'Xcode/iOS Simulator checks require macOS with Xcode; not available in Windows PowerShell'
}

Write-Host ""
Write-Host ("Summary: {0} passed, {1} failed, {2} skipped" -f $passed.Count, $failed.Count, $skipped.Count) -ForegroundColor Cyan
if ($failed.Count -gt 0) { exit 1 }
exit 0
