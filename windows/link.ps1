# Links dots configs into place on Windows. Run from an elevated PowerShell
# (symlinks need admin unless Developer Mode is on):
#   powershell -ExecutionPolicy Bypass -File windows\link.ps1
# Existing files that aren't already the right link are renamed to *.bak.
# Plain ASCII on purpose (Windows PowerShell 5.1 reads BOM-less files as ANSI).

param(
    [string]$UserHome = $HOME,
    [string]$Documents = [Environment]::GetFolderPath('MyDocuments'),
    [switch]$WindowsPowerShell   # also link the profile for Windows PowerShell 5.1
)

$ErrorActionPreference = 'Stop'
$dots = Split-Path -Parent $PSScriptRoot

$links = @(
    @{ Link = Join-Path $UserHome '.config\wezterm'
       Target = Join-Path $dots 'config\wezterm' }
    @{ Link = Join-Path $env:LOCALAPPDATA 'nvim-win'
       Target = Join-Path $dots 'windows\config\nvim-win' }
    @{ Link = Join-Path $Documents 'PowerShell\Microsoft.PowerShell_profile.ps1'
       Target = Join-Path $dots 'config\powershell\Microsoft.PowerShell_profile.ps1' }
    @{ Link = Join-Path $env:APPDATA 'sioyek\keys_user.config'
       Target = Join-Path $dots 'config\sioyek\keys_user.config' }
    @{ Link = Join-Path $env:APPDATA 'sioyek\prefs_user.config'
       Target = Join-Path $dots 'windows\config\sioyek\prefs_user.config' }
    # PowerToys Keyboard Manager: Caps -> Ctrl, Copilot key -> Hermes (quit PowerToys first).
    @{ Link = Join-Path $env:LOCALAPPDATA 'Microsoft\PowerToys\Keyboard Manager\default.json'
       Target = Join-Path $dots 'windows\powertoys\keyboard.json' }
)
if ($WindowsPowerShell) {
    $links += @{ Link = Join-Path $Documents 'WindowsPowerShell\Microsoft.PowerShell_profile.ps1'
                 Target = Join-Path $dots 'config\powershell\Microsoft.PowerShell_profile.ps1' }
}

foreach ($l in $links) {
    $link = $l.Link; $target = $l.Target
    if (-not (Test-Path -LiteralPath $target)) { Write-Host "[skip] missing $target"; continue }

    $item = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
    if ($item) {
        if ($item.LinkType -eq 'SymbolicLink' -and @($item.Target)[0] -eq $target) {
            Write-Host "[ok]   $link"; continue
        }
        if ($item.LinkType) { $item.Delete() }    # wrong link: drop the link only, never its target
        else {
            $bak = "$link.bak"
            if (Test-Path -LiteralPath $bak) { $bak = "$link.$(Get-Date -Format yyyyMMddHHmmss).bak" }
            Move-Item -LiteralPath $link -Destination $bak
            Write-Host "[bak]  $link -> $bak"
        }
    }

    New-Item -ItemType Directory -Force (Split-Path -Parent $link) | Out-Null
    New-Item -ItemType SymbolicLink -Path $link -Target $target | Out-Null
    Write-Host "[link] $link -> $target"
}
