# Desktop and taskbar shortcuts for the two terminals, both opening WezTerm:
#   NixOS       WSL NixOS, straight into nvim   icon: assets\icons\nixos.ico  (flat snowflake, #7EBAE4)
#   PowerShell  pwsh in ~                       icon: assets\icons\pwsh.ico  (PowerShell 7, dark)
# Creates the desktop ones if missing; taskbar pins are only updated (pin by hand once).
# Rerun after changing an icon. nixos.ico is built from nixos.svg (Simple Icons, recoloured).

$icons = Join-Path (Split-Path -Parent $PSScriptRoot) 'assets\icons'
$wezterm = 'C:\Program Files\WezTerm\wezterm-gui.exe'
$shortcuts = @(
    @{ Name = 'NixOS'; Icon = "$icons\nixos.ico"
       Args = 'start -- wsl.exe -d NixOS -e /run/current-system/sw/bin/bash -lc "cd ~; nvim; exec $SHELL -l"' }
    @{ Name = 'PowerShell'; Icon = "$icons\pwsh.ico"
       Args = "start --cwd $HOME" }
)
$places = @(
    @{ Dir = [Environment]::GetFolderPath('Desktop'); Create = $true }
    @{ Dir = "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar"; Create = $false }
)

$shell = New-Object -ComObject WScript.Shell
foreach ($place in $places) {
    foreach ($s in $shortcuts) {
        $path = Join-Path $place.Dir "$($s.Name).lnk"
        if (-not (Test-Path $path) -and -not $place.Create) { continue }
        $lnk = $shell.CreateShortcut($path)
        $lnk.TargetPath = $wezterm
        $lnk.Arguments = $s.Args
        $lnk.WorkingDirectory = $HOME
        $lnk.IconLocation = "$($s.Icon),0"
        $lnk.Save()
        "  $path"
    }
}

# WSL's own NixOS entry (Start menu NixOS.lnk + Windows Terminal profile) both use shortcut.ico in
# the distro folder; WSL writes the colourful logo there on install, so swap it (original -> .orig).
$distro = Get-ChildItem HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss -ErrorAction SilentlyContinue |
    Get-ItemProperty | Where-Object DistributionName -eq 'NixOS'
if ($distro) {
    $ico = Join-Path $distro.BasePath 'shortcut.ico'
    if ((Test-Path $ico) -and -not (Test-Path "$ico.orig")) { Copy-Item $ico "$ico.orig" }
    Copy-Item "$icons\nixos.ico" $ico -Force
    "  $ico"
}

# Explorer caches icons per path; make it look again.
ie4uinit.exe -show
