<#
.SYNOPSIS
  NIV CAR MEDIA - Windows development environment report (READ-ONLY).

.DESCRIPTION
  Lists installed tools, disks, and any existing NIV CAR MEDIA / Claude folders.
  It installs, changes and deletes nothing. The report is printed and saved to a text file.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\scripts\check-env.ps1
#>
[CmdletBinding()]
param(
    [string]$OutFile = (Join-Path (Get-Location) "env-report.txt")
)

$ErrorActionPreference = 'Continue'
$lines = New-Object System.Collections.Generic.List[string]
function Add-Line([string]$text) { $lines.Add($text); Write-Host $text }

function Get-ToolVersion([string]$name, [string[]]$versionArgs = @('--version')) {
    $cmd = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $cmd) { return 'NOT INSTALLED' }
    try {
        # Collect everything first, then check the exit code: stopping a native command
        # early can lose it. A failing tool must not have its error text shown as a version.
        $all = @(& $cmd.Source @versionArgs 2>&1)
        $code = $LASTEXITCODE
        $out = $all | Where-Object { "$_".Trim() -ne '' } | Select-Object -First 1
        if ($code -ne 0) {
            # The Windows "python" / "python3" App Execution Alias only offers the Store install.
            if ($cmd.Source -match '\\WindowsApps\\') {
                return ("NOT INSTALLED (only the Microsoft Store shortcut)   [{0}]" -f $cmd.Source)
            }
            return ("installed, but '{0} {1}' failed (exit code {2})   [{3}]" -f $name, ($versionArgs -join ' '), $code, $cmd.Source)
        }
        return ("{0}   [{1}]" -f "$out".Trim(), $cmd.Source)
    } catch {
        return ("installed, version check failed   [{0}]" -f $cmd.Source)
    }
}

Add-Line "NIV CAR MEDIA - environment report"
Add-Line ("Generated: {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm'))
Add-Line ""

# --- System ---------------------------------------------------------------
Add-Line "== System =="
try {
    $os = Get-CimInstance Win32_OperatingSystem
    # On Hebrew and Arabic Windows the caption starts with invisible direction marks (U+200E/U+200F).
    $caption = ($os.Caption -replace ('[{0}{1}]' -f [char]0x200E, [char]0x200F), '').Trim()
    Add-Line ("OS:          {0} {1} (build {2}, {3})" -f $caption, $os.Version, $os.BuildNumber, $os.OSArchitecture)
    Add-Line ("RAM:         {0:N1} GB" -f ($os.TotalVisibleMemorySize / 1MB))
} catch { Add-Line "OS:          (could not read)" }
try {
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    Add-Line ("CPU:         {0}" -f $cpu.Name.Trim())
} catch {}
Add-Line ("PowerShell:  {0}" -f $PSVersionTable.PSVersion)
Add-Line ""

# --- Disks ----------------------------------------------------------------
Add-Line "== Disks =="
Get-PSDrive -PSProvider FileSystem | ForEach-Object {
    if ($_.Used -ne $null) {
        Add-Line ("{0}:  free {1:N1} GB of {2:N1} GB   {3}" -f $_.Name, ($_.Free / 1GB), (($_.Used + $_.Free) / 1GB), $_.Description)
    }
}
Add-Line ""

# --- Tools ----------------------------------------------------------------
Add-Line "== Development tools =="
$tools = [ordered]@{
    'Node.js'          = @('node', @('--version'))
    'npm'              = @('npm', @('--version'))
    'Git'              = @('git', @('--version'))
    'Claude Code'      = @('claude', @('--version'))
    'GitHub CLI'       = @('gh', @('--version'))
    'Vercel CLI'       = @('vercel', @('--version'))
    'Python'           = @('python', @('--version'))
    'Python launcher'  = @('py', @('--version'))
    'Swift'            = @('swift', @('--version'))
    'VS Code'          = @('code', @('--version'))
    'Cursor'           = @('cursor', @('--version'))
    'Docker'           = @('docker', @('--version'))
}
foreach ($entry in $tools.GetEnumerator()) {
    Add-Line ("{0,-16} {1}" -f ($entry.Key + ':'), (Get-ToolVersion $entry.Value[0] $entry.Value[1]))
}

# WSL prints UTF-16 unless told otherwise.
$env:WSL_UTF8 = '1'
if (Get-Command wsl.exe -ErrorAction SilentlyContinue) {
    $distros = (& wsl.exe --list --quiet 2>$null) | Where-Object { "$_".Trim() -ne '' }
    if ($distros) { Add-Line ("WSL:             installed, distros: {0}" -f (($distros | ForEach-Object { "$_".Trim() }) -join ', ')) }
    else { Add-Line "WSL:             wsl.exe present, no Linux distribution installed" }
} else {
    Add-Line "WSL:             NOT INSTALLED"
}

function Get-StoreAppVersion([string]$pattern) {
    # Get-AppxPackage exists only on Windows and fails in some PowerShell 7 builds.
    if (-not (Get-Command Get-AppxPackage -ErrorAction SilentlyContinue)) { return 'unknown (Get-AppxPackage unavailable)' }
    try {
        $pkg = Get-AppxPackage -Name $pattern -ErrorAction Stop | Select-Object -First 1
        if ($pkg) { return $pkg.Version } else { return 'not installed' }
    } catch {
        return 'unknown (run in Windows PowerShell 5.1 to check)'
    }
}
Add-Line ("Apple Devices:   {0}" -f (Get-StoreAppVersion '*AppleDevices*'))
Add-Line ("iTunes:          {0}" -f (Get-StoreAppVersion '*iTunes*'))
Add-Line ""

# --- Existing project / Claude folders --------------------------------------
Add-Line "== Existing NIV CAR MEDIA folders (depth 4) =="
$roots = @(
    (Join-Path $HOME 'Desktop'), (Join-Path $HOME 'Documents'), (Join-Path $HOME 'Downloads'),
    (Join-Path $HOME 'source'), (Join-Path $HOME 'Projects'), (Join-Path $HOME 'OneDrive')
) | Where-Object { Test-Path $_ }
# Also scan the root of every other drive (external drives included).
$roots += Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -ne "$env:SystemDrive\" -and $_.Used -ne $null } | ForEach-Object { $_.Root }

$found = @()
foreach ($root in $roots) {
    $found += Get-ChildItem -Path $root -Directory -Recurse -Depth 4 -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match 'niv.?car|car.?media' } |
        Select-Object -ExpandProperty FullName
}
if ($found) { $found | Sort-Object -Unique | ForEach-Object { Add-Line "  $_" } } else { Add-Line "  none found" }
Add-Line ""

Add-Line "== Claude folders =="
$claudeHome = Join-Path $HOME '.claude'
Add-Line ("~/.claude:       {0}" -f $(if (Test-Path $claudeHome) { 'exists' } else { 'missing (fresh install)' }))
foreach ($root in ($roots | Where-Object { $_ -match '^[A-Z]:\\$' })) {
    Get-ChildItem -Path $root -Directory -Recurse -Depth 2 -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^\.?claude' } |
        ForEach-Object { Add-Line ("  backup candidate: {0}" -f $_.FullName) }
}
Add-Line ""

$lines | Out-File -FilePath $OutFile -Encoding utf8
Write-Host ""
Write-Host "Report saved to $OutFile"
