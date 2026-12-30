# Builds hermes-toggle.exe (Copilot key helper) into %LOCALAPPDATA%\dots and makes it start
# Hermes minimized at login. No admin, no SDK:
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
