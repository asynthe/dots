# Desktop and taskbar shortcuts, all opening WezTerm:
#   NixOS       WSL NixOS, straight into nvim   icon: assets\icons\nixos.ico  (flat snowflake, #7EBAE4)
#   PowerShell  pwsh in ~                       icon: assets\icons\pwsh.ico  (PowerShell 7, dark)
#   Notes       sakuhin's 0000_notes in nvim + sioyek (dev.ps1)   icon: assets\icons\notepad7.ico
# Creates the desktop ones if missing; taskbar pins are only updated (pin by hand once).
# Rerun after changing an icon. nixos.ico is built from nixos.svg (Simple Icons, recoloured).
# notepad7.ico is notepad7.svg rendered with typst (magick drops the gradients); notepad95.ico is
# the Win95 version, notepad95.png (32px) scaled up with magick -sample.
# One only: .\shortcuts.ps1 -Name PowerShell
param([string[]]$Name = @('NixOS', 'PowerShell', 'Notes'))

$icons = Join-Path (Split-Path -Parent $PSScriptRoot) 'assets\icons'
$wezterm = 'C:\Program Files\WezTerm\wezterm-gui.exe'
$sakuhin = "$HOME\Desktop\git\sakuhin"
$shortcuts = @(
    @{ Name = 'NixOS'; Icon = "$icons\nixos.ico"
       Args = 'start -- wsl.exe -d NixOS -e /run/current-system/sw/bin/bash -lc "cd ~; nvim; exec $SHELL -l"' }
    @{ Name = 'PowerShell'; Icon = "$icons\pwsh.ico"
       Args = "start --cwd $HOME"
       AppId = 'org.wezfurlong.wezterm' } # WezTerm's own ID, so its windows group under this pin
    @{ Name = 'Notes'; Icon = "$icons\notepad7.ico"
       Args = "start --cwd `"$sakuhin`" -- pwsh -NoLogo -NoProfile -File `"$sakuhin\dev.ps1`" -Edit 0000_notes" }
) | Where-Object { $_.Name -in $Name }
$places = @(
    @{ Dir = [Environment]::GetFolderPath('Desktop'); Create = $true }
    @{ Dir = "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar"; Create = $false }
)

# WScript.Shell can't set a shortcut's AppUserModelID, the property store can.
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class LnkAppId {
    [StructLayout(LayoutKind.Sequential, Pack = 4)] struct Key { public Guid Fmt; public uint Pid; }
    [StructLayout(LayoutKind.Sequential)] struct Var { public ushort Type, A, B, C; public IntPtr Ptr, Pad; }
    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IStore {
        void GetCount(out uint n); void GetAt(uint i, out Key k); void GetValue(ref Key k, out Var v);
        void SetValue(ref Key k, ref Var v); void Commit();
    }
    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
    static extern void SHGetPropertyStoreFromParsingName(string path, IntPtr ctx, int flags, ref Guid iid, out IStore s);
    public static void Set(string path, string id) {
        var iid = typeof(IStore).GUID;
        var key = new Key { Fmt = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3"), Pid = 5 };
        var v = new Var { Type = 31, Ptr = Marshal.StringToCoTaskMemUni(id) };
        IStore s;
        SHGetPropertyStoreFromParsingName(path, IntPtr.Zero, 2, ref iid, out s); // 2 = read/write
        try { s.SetValue(ref key, ref v); s.Commit(); }
        finally { Marshal.ReleaseComObject(s); Marshal.FreeCoTaskMem(v.Ptr); }
    }
}
'@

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
        if ($s.AppId) { [LnkAppId]::Set($path, $s.AppId) }
        "  $path"
    }
}

# WSL's own NixOS entry (Start menu NixOS.lnk + Windows Terminal profile) both use shortcut.ico in
# the distro folder; WSL writes the colourful logo there on install, so swap it (original -> .orig).
$distro = Get-ChildItem HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss -ErrorAction SilentlyContinue |
    Get-ItemProperty | Where-Object DistributionName -eq 'NixOS'
if ($distro -and 'NixOS' -in $Name) {
    $ico = Join-Path $distro.BasePath 'shortcut.ico'
    if ((Test-Path $ico) -and -not (Test-Path "$ico.orig")) { Copy-Item $ico "$ico.orig" }
    Copy-Item "$icons\nixos.ico" $ico -Force
    "  $ico"
}

# Explorer caches icons per path; make it look again.
ie4uinit.exe -show
