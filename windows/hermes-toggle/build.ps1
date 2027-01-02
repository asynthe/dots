# Builds hermes-toggle.exe (Copilot key helper) into %LOCALAPPDATA%\dots and makes it start
# Hermes minimized at login. Points the Hermes shortcuts at it too, to open maximized. No admin, no SDK:
#   powershell -ExecutionPolicy Bypass -File windows\hermes-toggle\build.ps1

$ErrorActionPreference = 'Stop'
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$outDir = Join-Path $env:LOCALAPPDATA 'dots'
$out = Join-Path $outDir 'hermes-toggle.exe'

New-Item -ItemType Directory -Force $outDir | Out-Null
& $csc /nologo /target:winexe /optimize+ "/out:$out" (Join-Path $PSScriptRoot 'hermes-toggle.cs')
if ($LASTEXITCODE) { throw "csc failed ($LASTEXITCODE)" }
Write-Host "[built] $out"

Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'HermesStartup' -Value "`"$out`" --startup"
Write-Host '[login] Hermes starts minimized'

# Only shortcuts that exist; editing them in place keeps their app ID (taskbar grouping).
$hermes = Join-Path $env:LOCALAPPDATA 'hermes\hermes-agent\apps\desktop\release\win-unpacked\Hermes.exe'
$shell = New-Object -ComObject WScript.Shell
@(
    (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Hermes.lnk')
    (Join-Path ([Environment]::GetFolderPath('Programs')) 'Hermes.lnk')
    (Join-Path $env:APPDATA 'Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar\Hermes.lnk')
) | Where-Object { Test-Path $_ } | ForEach-Object {
    $lnk = $shell.CreateShortcut($_)
    $lnk.TargetPath = $out
    $lnk.Arguments = '--full'
    $lnk.IconLocation = "$hermes,0"
    $lnk.Save()
    Write-Host "[shortcut] $_"
}
