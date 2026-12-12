<#
.SYNOPSIS
  NIV CAR MEDIA - read-only project check for Windows.
  Also runs on macOS and Linux with PowerShell 7.

.DESCRIPTION
  Hebrew instructions: docs/WINDOWS.md

  What it does:
    1. Lists the tools on this computer and what each one is needed for.
    2. Checks that the project files are complete and well formed: required
       files, Info.plist keys, the privacy manifest, asset catalogs and the App Store icon, JSON
       files, version numbers, shell-script line endings, and obvious secrets.
    3. If Swift is installed, builds and tests the core package.

  What it never does:
    - It does not create, change or delete any project file. The Swift build
      output goes to a folder in the system temp directory, outside the project.
    - It does not change the current directory of your PowerShell window.
    - It does not install anything or use the network.

  It cannot build the iOS app: Xcode and the iOS Simulator need macOS.

.PARAMETER SkipSwiftTests
  Build the core package but do not run its tests.

.PARAMETER SkipSwift
  Do not use Swift at all (fast file checks only).

.PARAMETER ReportPath
  Optional. Also save a plain-text report to this path (outside the project,
  for example your Desktop). Nothing is written unless you pass this.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\verify-project.ps1

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\verify-project.ps1 -SkipSwift -ReportPath "$env:USERPROFILE\Desktop\niv-verify.txt"

.NOTES
  Exit code 0: no failures (warnings are allowed). Exit code 1: at least one failure.
  This file is ASCII only, so Windows PowerShell 5.1 reads it correctly.
#>
[CmdletBinding()]
param(
    [switch]$SkipSwiftTests,
    [switch]$SkipSwift,
    [string]$ReportPath = ''
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$results = [System.Collections.Generic.List[object]]::new()
$utf8 = [System.Text.UTF8Encoding]::new($false)

function Add-Result {
    param([string]$Status, [string]$Message, [string]$Hint = '')
    $results.Add([pscustomobject]@{ Status = $Status; Message = $Message; Hint = $Hint })
    $colors = @{ PASS = 'Green'; FAIL = 'Red'; WARN = 'Yellow'; SKIP = 'DarkYellow'; INFO = 'Gray' }
    Write-Host ('[{0}] {1}' -f $Status, $Message) -ForegroundColor $colors[$Status]
    if ($Hint) { Write-Host ('       -> {0}' -f $Hint) -ForegroundColor DarkGray }
}

function Write-Section([string]$Title) {
    Write-Host ''
    Write-Host ('== {0} ==' -f $Title) -ForegroundColor Cyan
}

function Get-ProjectPath([string]$Relative) {
    Join-Path $repo $Relative
}

function Read-Utf8([string]$Path) {
    [System.IO.File]::ReadAllText($Path, $utf8)
}

function Get-RelativePath([string]$FullPath) {
    $FullPath.Substring($repo.Length).TrimStart('\', '/') -replace '\\', '/'
}

# Runs `<tool> <args>` and returns the first output line, or $null when the tool
# is missing or does not work (for example the Windows "python" Store alias).
function Get-ToolVersion([string]$Name, [string[]]$VersionArgs) {
    $command = Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $command) { return $null }
    $ErrorActionPreference = 'Continue'
    try {
        # Collect everything first: stopping a native command early can lose its exit code.
        $output = @(& $command.Source @VersionArgs 2>&1)
        if ($LASTEXITCODE -ne 0) { return $null }
        $text = ("$($output | Select-Object -First 1)").Trim()
        if (-not $text) { $text = '(version not reported)' }
        return [pscustomobject]@{ Path = $command.Source; Version = $text }
    } catch {
        return $null
    }
}

$onWindows = $env:OS -eq 'Windows_NT'
$onMac = (-not $onWindows) -and (Test-Path '/System/Library/CoreServices/SystemVersion.plist')

Write-Host 'NIV CAR MEDIA - project check (read-only)' -ForegroundColor Cyan
Write-Host ('Project folder: {0}' -f $repo)
Write-Host 'Hebrew instructions: docs/WINDOWS.md'

# ---------------------------------------------------------------------------
Write-Section '1. Tools on this computer'

$psVersion = $PSVersionTable.PSVersion
if ($psVersion.Major -lt 5 -or ($psVersion.Major -eq 5 -and $psVersion.Minor -lt 1)) {
    Add-Result FAIL "PowerShell $psVersion is too old (5.1 or newer is needed)" 'Install PowerShell 7 from https://aka.ms/powershell'
} else {
    Add-Result PASS ('PowerShell {0} ({1})' -f $psVersion, $PSVersionTable.PSEdition)
}

$git = Get-ToolVersion 'git' @('--version')
if ($git) {
    Add-Result PASS "Git: $($git.Version)"
} else {
    Add-Result WARN 'Git is not installed. It is needed to keep history and to push to GitHub.' 'Install from https://git-scm.com/download/win , then open a new PowerShell window.'
}

$swift = $null
if (-not $SkipSwift) { $swift = Get-ToolVersion 'swift' @('--version') }
if ($SkipSwift) {
    Add-Result SKIP 'Swift check skipped (-SkipSwift)'
} elseif ($swift) {
    Add-Result PASS "Swift: $($swift.Version)"
} else {
    $hint = 'Optional. Needed only to run the core tests on this computer. Windows: https://www.swift.org/install/windows/ (needs Visual Studio Build Tools), or install Swift inside WSL and run scripts/test-core.sh there.'
    Add-Result WARN 'Swift is not installed, so the core tests cannot run here.' $hint
}

if ($onWindows) {
    if (Get-Command 'wsl.exe' -ErrorAction SilentlyContinue) {
        Add-Result INFO 'WSL is available (optional way to run the core tests with Swift for Linux).'
    } else {
        Add-Result INFO 'WSL is not installed (optional). Install with: wsl --install (needs administrator rights and a restart).'
    }
}

$python = Get-ToolVersion 'py' @('-3', '--version')
if (-not $python) { $python = Get-ToolVersion 'python3' @('--version') }
if (-not $python) { $python = Get-ToolVersion 'python' @('--version') }
if ($python) {
    Add-Result PASS "Python: $($python.Version)"
} else {
    Add-Result INFO 'Python is not installed (optional, only for scripts/generate_app_icon.py).'
}

$node = Get-ToolVersion 'node' @('--version')
if ($node) {
    Add-Result PASS "Node.js: $($node.Version)"
} else {
    Add-Result INFO 'Node.js is not installed (optional, only for the website).'
}

if ($onMac) {
    $xcodebuild = Get-ToolVersion 'xcodebuild' @('-version')
    if ($xcodebuild) { Add-Result PASS "Xcode: $($xcodebuild.Version)" }
    else { Add-Result WARN 'Xcode is not installed.' 'Install Xcode from the Mac App Store to build the iOS app.' }
    $xcodegen = Get-ToolVersion 'xcodegen' @('--version')
    if ($xcodegen) { Add-Result PASS "XcodeGen: $($xcodegen.Version)" }
    else { Add-Result WARN 'XcodeGen is not installed.' 'brew install xcodegen' }
} else {
    Add-Result INFO 'Xcode, the iOS Simulator and app signing need a Mac (local or cloud). That is expected on this computer.'
}

# ---------------------------------------------------------------------------
Write-Section '2. Project files'

$required = @(
    'project.yml',
    'README.md',
    'CHANGELOG.md',
    'App/Application/NivCarMediaApp.swift',
    'App/Application/AppEnvironment.swift',
    'App/Platform/MotionDrivingMonitor.swift',
    'App/Supporting/Info.plist',
    'App/Resources/PrivacyInfo.xcprivacy',
    'App/Resources/Assets.xcassets/Contents.json',
    'App/Resources/Localizable.xcstrings',
    'AppUITests/NivCarMediaUITests.swift',
    'Packages/NivCarMediaCore/Package.swift',
    'Packages/NivCarMediaCore/Sources/NivCarMediaCore/Domain/ServiceCatalog.swift',
    'Packages/NivCarMediaCore/Tests/NivCarMediaCoreTests/HomeTests.swift',
    'scripts/ci-ios-test.sh',
    'scripts/test-core.sh',
    'docs/WINDOWS.md'
)
$missing = @($required | Where-Object { -not (Test-Path (Get-ProjectPath $_) -PathType Leaf) })
if ($missing.Count -eq 0) {
    Add-Result PASS ('All {0} required files are present' -f $required.Count)
} else {
    foreach ($relative in $missing) {
        Add-Result FAIL "Missing required file: $relative" 'The project copy is incomplete. Extract the whole zip again, or run: git status'
    }
}

# Info.plist: parsed without fetching the DTD from the network.
$plistPath = Get-ProjectPath 'App/Supporting/Info.plist'
if (Test-Path $plistPath -PathType Leaf) {
    try {
        $settings = [System.Xml.XmlReaderSettings]::new()
        $settings.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
        $settings.XmlResolver = $null
        $reader = [System.Xml.XmlReader]::Create([System.IO.StringReader]::new((Read-Utf8 $plistPath)), $settings)
        $plist = [System.Xml.XmlDocument]::new()
        $plist.XmlResolver = $null
        $plist.Load($reader)
        $reader.Close()

        $keys = @($plist.SelectNodes('/plist/dict/key') | ForEach-Object { $_.InnerText })
        $neededKeys = @(
            'CFBundleShortVersionString', 'CFBundleVersion', 'NSMotionUsageDescription',
            'UILaunchScreen', 'UISupportedInterfaceOrientations', 'UISupportedInterfaceOrientations~ipad'
        )
        $missingKeys = @($neededKeys | Where-Object { $keys -notcontains $_ })
        if ($missingKeys.Count -eq 0) {
            Add-Result PASS 'Info.plist is valid and has the required keys'
        } else {
            Add-Result FAIL ('Info.plist is missing: {0}' -f ($missingKeys -join ', ')) 'Add them under targets > NivCarMedia > info > properties in project.yml, then run xcodegen on a Mac.'
        }

        $ipad = @($plist.SelectNodes("/plist/dict/key[.='UISupportedInterfaceOrientations~ipad']/following-sibling::array[1]/string") | ForEach-Object { $_.InnerText })
        if ($ipad.Count -eq 4) {
            Add-Result PASS 'iPad supports all four orientations (required for iPad multitasking uploads)'
        } elseif ($keys -contains 'UISupportedInterfaceOrientations~ipad') {
            Add-Result FAIL ('iPad lists {0} orientations; App Store Connect requires all 4' -f $ipad.Count)
        }

        # Design 2's Hebrew serif font: listed, present, and shipped with its license.
        $fonts = @($plist.SelectNodes("/plist/dict/key[.='UIAppFonts']/following-sibling::array[1]/string") | ForEach-Object { $_.InnerText })
        $fontProblems = @()
        foreach ($font in $fonts) {
            if (-not (Test-Path (Get-ProjectPath "App/Resources/Fonts/$font") -PathType Leaf)) { $fontProblems += "App/Resources/Fonts/$font is missing" }
        }
        if ($fonts -notcontains 'FrankRuhlLibre-Variable.ttf') { $fontProblems += 'UIAppFonts does not list FrankRuhlLibre-Variable.ttf' }
        $ofl = Get-ProjectPath 'App/Resources/Fonts/OFL.txt'
        if (-not ((Test-Path $ofl -PathType Leaf) -and ((Read-Utf8 $ofl) -match 'SIL Open Font License'))) { $fontProblems += 'App/Resources/Fonts/OFL.txt (the font license) is missing' }
        if (-not ((Read-Utf8 (Get-ProjectPath 'project.yml')) -match 'UIAppFonts:\s*\r?\n\s*-\s*FrankRuhlLibre-Variable\.ttf')) { $fontProblems += 'project.yml does not list the font under UIAppFonts' }
        if ($fontProblems.Count -eq 0) {
            Add-Result PASS 'Bundled font Frank Ruhl Libre is listed in UIAppFonts and ships with its SIL OFL license'
        } else {
            foreach ($problem in $fontProblems) { Add-Result FAIL "Font: $problem" 'Design 2 needs the font and its license in App/Resources/Fonts, listed under UIAppFonts in project.yml.' }
        }
    } catch {
        Add-Result FAIL "Info.plist could not be read: $($_.Exception.Message)" 'The file must be valid XML. Compare it with the copy in git: git diff App/Supporting/Info.plist'
    }
}

# Privacy manifest. App Store Connect rejects uploads that use a "required reason"
# API (this app uses UserDefaults) without declaring it. Parsed without the network.
$privacyPath = Get-ProjectPath 'App/Resources/PrivacyInfo.xcprivacy'
if (Test-Path $privacyPath -PathType Leaf) {
    try {
        $settings = [System.Xml.XmlReaderSettings]::new()
        $settings.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
        $settings.XmlResolver = $null
        $reader = [System.Xml.XmlReader]::Create([System.IO.StringReader]::new((Read-Utf8 $privacyPath)), $settings)
        $privacy = [System.Xml.XmlDocument]::new()
        $privacy.XmlResolver = $null
        $privacy.Load($reader)
        $reader.Close()

        $problems = [System.Collections.Generic.List[string]]::new()
        $tracking = $privacy.SelectSingleNode("/plist/dict/key[.='NSPrivacyTracking']/following-sibling::*[1]")
        if (-not $tracking -or $tracking.Name -ne 'false') { $problems.Add('NSPrivacyTracking must be false') }
        foreach ($key in 'NSPrivacyTrackingDomains', 'NSPrivacyCollectedDataTypes') {
            $node = $privacy.SelectSingleNode("/plist/dict/key[.='$key']/following-sibling::*[1]")
            if (-not $node -or $node.Name -ne 'array' -or $node.HasChildNodes) { $problems.Add("$key must be an empty array") }
        }
        $apiTypes = "/plist/dict/key[.='NSPrivacyAccessedAPITypes']/following-sibling::array[1]/dict"
        $userDefaults = "$apiTypes[key[.='NSPrivacyAccessedAPIType']/following-sibling::string[1][.='NSPrivacyAccessedAPICategoryUserDefaults']]"
        $reasons = @($privacy.SelectNodes("$userDefaults/key[.='NSPrivacyAccessedAPITypeReasons']/following-sibling::array[1]/string") | ForEach-Object { $_.InnerText })
        if ($reasons -notcontains 'CA92.1') { $problems.Add('UserDefaults (NSPrivacyAccessedAPICategoryUserDefaults) must be declared with reason CA92.1') }

        if ($problems.Count -eq 0) {
            Add-Result PASS 'PrivacyInfo.xcprivacy is valid: no tracking, no collected data, UserDefaults declared with reason CA92.1'
        } else {
            foreach ($problem in $problems) {
                Add-Result FAIL "PrivacyInfo.xcprivacy: $problem" 'Compare it with the copy in git: git diff App/Resources/PrivacyInfo.xcprivacy'
            }
        }
    } catch {
        Add-Result FAIL "PrivacyInfo.xcprivacy could not be read: $($_.Exception.Message)" 'The file must be valid XML. Compare it with the copy in git: git diff App/Resources/PrivacyInfo.xcprivacy'
    }

    # The file only counts if the app target copies it into the bundle.
    $projectSpec = Read-Utf8 (Get-ProjectPath 'project.yml')
    if ($projectSpec -match '(?m)^\s*-\s*path:\s*App/Resources/PrivacyInfo\.xcprivacy\s*\r?\n\s*buildPhase:\s*resources\s*$') {
        Add-Result PASS 'project.yml copies PrivacyInfo.xcprivacy into the app (resources build phase)'
    } else {
        Add-Result FAIL 'project.yml does not list App/Resources/PrivacyInfo.xcprivacy with buildPhase: resources' 'Add it under targets > NivCarMedia > sources in project.yml, then run xcodegen on a Mac.'
    }
}

# Asset catalogs and the App Store icon.
$assetsPath = Get-ProjectPath 'App/Resources/Assets.xcassets'
if (Test-Path $assetsPath -PathType Container) {
    $assetErrors = 0
    foreach ($file in @(Get-ChildItem $assetsPath -Filter 'Contents.json' -Recurse -File)) {
        try {
            $asset = (Read-Utf8 $file.FullName) | ConvertFrom-Json
            $images = @()
            if ($asset.PSObject.Properties['images']) { $images = @($asset.images) }
            foreach ($image in $images) {
                if (-not $image.PSObject.Properties['filename']) { continue }
                $imagePath = Join-Path $file.DirectoryName $image.filename
                if (-not (Test-Path $imagePath -PathType Leaf)) {
                    throw "it references $($image.filename), which does not exist"
                }
            }
        } catch {
            $assetErrors++
            Add-Result FAIL ('Asset catalog file {0}: {1}' -f (Get-RelativePath $file.FullName), $_.Exception.Message)
        }
    }
    if ($assetErrors -eq 0) { Add-Result PASS 'Asset catalog metadata is valid and every referenced image exists' }

    $iconPath = Join-Path $assetsPath 'AppIcon.appiconset/AppIcon-1024.png'
    if (Test-Path $iconPath -PathType Leaf) {
        $header = [System.IO.File]::ReadAllBytes($iconPath)
        $isPng = $header.Length -gt 25 -and $header[1] -eq 0x50 -and $header[2] -eq 0x4E -and $header[3] -eq 0x47
        if (-not $isPng) {
            Add-Result FAIL 'AppIcon-1024.png is not a PNG file'
        } else {
            $width = ([int]$header[16] -shl 24) -bor ([int]$header[17] -shl 16) -bor ([int]$header[18] -shl 8) -bor [int]$header[19]
            $height = ([int]$header[20] -shl 24) -bor ([int]$header[21] -shl 16) -bor ([int]$header[22] -shl 8) -bor [int]$header[23]
            $colorType = [int]$header[25]
            if ($width -ne 1024 -or $height -ne 1024) {
                Add-Result FAIL ('App icon is {0}x{1}; it must be 1024x1024' -f $width, $height) 'Run: python scripts/generate_app_icon.py'
            } elseif ($colorType -eq 4 -or $colorType -eq 6) {
                Add-Result FAIL 'App icon has an alpha channel; the App Store rejects transparent icons' 'Run: python scripts/generate_app_icon.py'
            } else {
                Add-Result PASS 'App icon is 1024x1024 without transparency'
            }
        }
    } else {
        Add-Result FAIL 'App icon AppIcon-1024.png is missing' 'Run: python scripts/generate_app_icon.py'
    }
} else {
    Add-Result FAIL 'App/Resources/Assets.xcassets folder is missing'
}

# Every JSON file and the string catalog must parse.
$jsonFiles = @(Get-ChildItem (Get-ProjectPath 'App') -Recurse -File | Where-Object { $_.Extension -in '.json', '.xcstrings' })
$badJson = 0
foreach ($file in $jsonFiles) {
    try { $null = (Read-Utf8 $file.FullName) | ConvertFrom-Json }
    catch {
        $badJson++
        Add-Result FAIL ('Invalid JSON in {0}: {1}' -f (Get-RelativePath $file.FullName), $_.Exception.Message)
    }
}
if ($badJson -eq 0) { Add-Result PASS ('{0} JSON and string-catalog files are valid' -f $jsonFiles.Count) }

# Version numbers must agree.
try {
    $projectYml = Read-Utf8 (Get-ProjectPath 'project.yml')
    $versionMatch = [regex]::Match($projectYml, 'MARKETING_VERSION:\s*"?([0-9][0-9.]*)"?')
    if (-not $versionMatch.Success) { throw 'MARKETING_VERSION not found in project.yml' }
    $version = $versionMatch.Groups[1].Value
    $changelogTop = [regex]::Match((Read-Utf8 (Get-ProjectPath 'CHANGELOG.md')), '(?m)^##\s+([0-9][0-9.]*)')
    $readmeHasVersion = (Read-Utf8 (Get-ProjectPath 'README.md')).Contains($version)
    if ($changelogTop.Success -and $changelogTop.Groups[1].Value -eq $version -and $readmeHasVersion) {
        Add-Result PASS "Version $version is the same in project.yml, CHANGELOG.md and README.md"
    } else {
        $top = if ($changelogTop.Success) { $changelogTop.Groups[1].Value } else { 'none' }
        Add-Result WARN ('Version mismatch: project.yml {0}, newest CHANGELOG entry {1}, README mentions it: {2}' -f $version, $top, $readmeHasVersion) 'Update the documents so they describe the same version.'
    }
} catch {
    Add-Result WARN "Could not compare version numbers: $($_.Exception.Message)"
}

# Shell scripts run on macOS and Linux (CI, cloud Mac): Windows line endings break them.
$crlfScripts = @(Get-ChildItem (Get-ProjectPath 'scripts') -Filter '*.sh' -File | Where-Object {
    (Read-Utf8 $_.FullName).Contains("`r`n")
})
if ($crlfScripts.Count -eq 0) {
    Add-Result PASS 'Shell scripts use Unix line endings'
} else {
    foreach ($file in $crlfScripts) {
        Add-Result FAIL "Windows line endings in scripts/$($file.Name) (it will fail on a Mac)" 'With Git: git add --renormalize . (the repository .gitattributes keeps *.sh as LF). In VS Code: click CRLF in the status bar and choose LF.'
    }
}

# Safety rules that live in code. The driver's rule never changes: video is
# blocked while driving for the driver, for anyone who has not answered, and for
# everyone when the driver question is off. Only a declared passenger may open
# video while driving, and only while passengerVideoWhileDrivingEnabled is on
# (owner decision of 2026-12-12, after docs/LEGAL_REVIEW_PASSENGER_MODE.md).
$policyPath = Get-ProjectPath 'Packages/NivCarMediaCore/Sources/NivCarMediaCore/Launch/SafetyPolicy.swift'
if (Test-Path $policyPath -PathType Leaf) {
    $policy = Read-Utf8 $policyPath
    $driverRules = [ordered]@{
        'the question turned off blocks video'  = 'guard asksIfDriver else \{ return \.blockedWhileDriving \}'
        'the driver is blocked'                 = 'case \.driver:\s*return \.blockedWhileDriving'
        'an unanswered question asks first'     = 'case \.unanswered:\s*return \.askIfDriver'
        'only a passenger reads the switch'     = 'case \.passenger:\s*return passengerVideoEnabled \? \.proceed : \.blockedWhileDriving'
        'unknown motion asks to confirm parked' = 'case \.unknown:[\s\S]*?return \.confirmParked'
    }
    $missing = @($driverRules.GetEnumerator() | Where-Object { $policy -notmatch $_.Value } | ForEach-Object { $_.Key })
    if ($missing.Count -eq 0) {
        Add-Result PASS 'The driver''s rules are in SafetyPolicy: driver, unanswered and question-off never open video while driving'
    } else {
        Add-Result FAIL ('SafetyPolicy no longer shows: {0}' -f ($missing -join '; ')) 'Video while driving must stay blocked for the driver. Only the passenger branch may read passengerVideoWhileDrivingEnabled.'
    }
    if ($policy -match '(?m)^\s*public static let passengerVideoWhileDrivingEnabled = (true|false)\s*$') {
        $state = if ($Matches[1] -eq 'true') { 'on (owner decision of 2026-12-12)' } else { 'off' }
        Add-Result PASS ('Passenger viewing while driving is {0}; iPhone screen only, CarPlay unchanged' -f $state)
    } else {
        Add-Result FAIL 'SafetyPolicy.passengerVideoWhileDrivingEnabled is missing or not a plain true/false' 'Keep it one line: public static let passengerVideoWhileDrivingEnabled = true (or false)'
    }
} else {
    Add-Result FAIL 'SafetyPolicy.swift is missing'
}

# The four designs only draw. Every tap on a service goes through
# HomeViewModel.select, where the one shared safety decision is made, so the
# design files must never open apps or pages, or answer safety steps themselves.
$designFiles = @()
foreach ($folder in 'App/DesignSystem', 'App/Features/Home/Layouts') {
    $path = Get-ProjectPath $folder
    if (Test-Path $path -PathType Container) {
        $designFiles += @(Get-ChildItem $path -Filter '*.swift' -File -Recurse)
    }
}
$pickerPath = Get-ProjectPath 'App/Features/Settings/ThemePickerView.swift'
if (Test-Path $pickerPath -PathType Leaf) { $designFiles += Get-Item $pickerPath }
$designForbidden = [ordered]@{
    'opens apps or links'        = '\bUIApplication\b|\bopenURL\b|\.open\(|\bURLOpening\b|\bLaunchExecutor\b|\bLaunchPlanner\b'
    'shows web pages'            = '\bSFSafariViewController\b|\bWKWebView\b|\bpresentInAppBrowser\b'
    'decides safety itself'      = '\bSafetyPolicy\b|\bconfirmParked\b|\banswerDriverQuestion\b|\bconfirmPassenger\b|\bupdateDrivingState\b|\bdeclareDriver\b'
}
$designViolations = 0
foreach ($file in $designFiles) {
    $text = Read-Utf8 $file.FullName
    foreach ($rule in $designForbidden.GetEnumerator()) {
        if ($text -match $rule.Value) {
            $designViolations++
            Add-Result FAIL ('Design file {0} {1}' -f (Get-RelativePath $file.FullName), $rule.Key) 'Designs only draw. Route every tap through context.select (HomeViewModel.select) so the shared safety decision applies.'
        }
    }
}
if ($designFiles.Count -eq 0) {
    Add-Result FAIL 'No design files found (App/DesignSystem, App/Features/Home/Layouts)'
} elseif ($designViolations -eq 0) {
    Add-Result PASS ('The {0} design files only draw: no app opening, no web views, no safety decisions of their own' -f $designFiles.Count)
}

# Secrets and signing material must never be in the project.
$skipFolders = '[\\/](\.git|\.build|\.swiftpm|DerivedData|build|node_modules|[^\\/]+\.xcodeproj)[\\/]'
$allFiles = @(Get-ChildItem $repo -Recurse -File -Force | Where-Object { $_.FullName -notmatch $skipFolders })
$signingFiles = @($allFiles | Where-Object { $_.Extension -in '.p12', '.p8', '.pem', '.key', '.cer', '.mobileprovision', '.provisionprofile' })
foreach ($file in $signingFiles) {
    Add-Result FAIL ('Signing or key file in the project: {0}' -f (Get-RelativePath $file.FullName)) 'Move it out of the project folder. Never commit or share it.'
}
$secretPatterns = [ordered]@{
    'private key'          = '-----BEGIN [A-Z ]*PRIVATE KEY-----'
    'GitHub token'         = '\b(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{36}|\bgithub_pat_[A-Za-z0-9_]{40,}'
    'AWS access key'       = '\bAKIA[0-9A-Z]{16}\b'
    'Google API key'       = '\bAIza[0-9A-Za-z_\-]{35}'
    'Slack token'          = '\bxox[abprs]-[A-Za-z0-9\-]{10,}'
    'API secret key (sk-)' = '\bsk-(ant-)?[A-Za-z0-9_\-]{24,}'
}
$textExtensions = '.swift', '.md', '.yml', '.yaml', '.json', '.plist', '.xcconfig', '.sh', '.ps1', '.py', '.txt', '.xcstrings', '.entitlements', '.env', ''
$secretHits = 0
foreach ($file in $allFiles) {
    if ($textExtensions -notcontains $file.Extension -or $file.Length -gt 2MB) { continue }
    $text = Read-Utf8 $file.FullName
    foreach ($name in $secretPatterns.Keys) {
        if ([regex]::IsMatch($text, $secretPatterns[$name])) {
            $secretHits++
            Add-Result FAIL ('Possible {0} in {1}' -f $name, (Get-RelativePath $file.FullName)) 'Remove it, and revoke the key at its provider if it was ever shared.'
        }
    }
}
if ($secretHits -eq 0 -and $signingFiles.Count -eq 0) {
    Add-Result PASS ('No secrets or signing files found ({0} files scanned)' -f $allFiles.Count)
}
if (Test-Path (Get-ProjectPath 'Config/Signing.local.xcconfig') -PathType Leaf) {
    Add-Result INFO 'Config/Signing.local.xcconfig exists. Git ignores it; do not include it in zips you share.'
}

# ---------------------------------------------------------------------------
Write-Section '3. Core package (Swift)'

if ($SkipSwift) {
    Add-Result SKIP 'Swift build and tests skipped (-SkipSwift)'
} elseif (-not $swift) {
    Add-Result SKIP 'Swift build and tests not run: Swift is not installed (see the hint in section 1)'
} else {
    $package = Get-ProjectPath 'Packages/NivCarMediaCore'
    # Build output goes to the temp folder so the project folder stays untouched.
    $scratch = Join-Path ([System.IO.Path]::GetTempPath()) 'niv-car-media-swift-build'
    Write-Host "Build folder (outside the project): $scratch"

    & $swift.Path build --package-path $package --scratch-path $scratch
    if ($LASTEXITCODE -eq 0) {
        Add-Result PASS 'Core package builds'
        if ($SkipSwiftTests) {
            Add-Result SKIP 'Core tests skipped (-SkipSwiftTests)'
        } else {
            & $swift.Path test --package-path $package --scratch-path $scratch
            if ($LASTEXITCODE -eq 0) {
                Add-Result PASS 'Core tests passed (see the Swift output above for the count)'
            } else {
                Add-Result FAIL "Core tests failed (exit code $LASTEXITCODE)" 'Scroll up to the lines marked with an X to see which test failed.'
            }
        }
    } else {
        Add-Result FAIL "Core package build failed (exit code $LASTEXITCODE)" 'Scroll up to the first "error:" line. On Windows, run from a new PowerShell window after installing Swift and Visual Studio Build Tools.'
    }
}

# ---------------------------------------------------------------------------
Write-Section '4. Needs a Mac (cannot be checked here)'
Add-Result INFO 'Building the iOS app, the UI tests on the iOS Simulator, signing, TestFlight upload: scripts/ci-ios-test.sh on a Mac, or the "iOS build + all tests" job in GitHub Actions.'

# ---------------------------------------------------------------------------
$counts = @{}
foreach ($status in 'PASS', 'FAIL', 'WARN', 'SKIP', 'INFO') {
    $counts[$status] = @($results | Where-Object { $_.Status -eq $status }).Count
}
Write-Host ''
$summary = 'Summary: {0} passed, {1} failed, {2} warnings, {3} skipped' -f $counts.PASS, $counts.FAIL, $counts.WARN, $counts.SKIP
$summaryColor = if ($counts.FAIL -gt 0) { 'Red' } elseif ($counts.WARN -gt 0) { 'Yellow' } else { 'Green' }
Write-Host $summary -ForegroundColor $summaryColor
if ($counts.FAIL -gt 0) {
    Write-Host 'Fix the [FAIL] lines above. Each one has a hint that starts with ->.' -ForegroundColor Red
}

if ($ReportPath) {
    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add('NIV CAR MEDIA - project check report')
    $lines.Add(('Date: {0:yyyy-MM-dd HH:mm}' -f (Get-Date)))
    $lines.Add("Project folder: $repo")
    $lines.Add('')
    foreach ($result in $results) {
        $lines.Add(('[{0}] {1}' -f $result.Status, $result.Message))
        if ($result.Hint) { $lines.Add(('       -> {0}' -f $result.Hint)) }
    }
    $lines.Add('')
    $lines.Add($summary)
    $fullReportPath = [System.IO.Path]::GetFullPath($ReportPath)
    [System.IO.File]::WriteAllLines($fullReportPath, $lines, $utf8)
    Write-Host "Report saved to: $fullReportPath"
}

if ($counts.FAIL -gt 0) { exit 1 }
exit 0
