# Force a plain black lock screen for the whole machine, including the boot / pre-sign-in screen.
# Needs admin:  Start-Process powershell -Verb RunAs -ArgumentList '-ExecutionPolicy Bypass -File windows\lockscreen-black.ps1'
# Undo: Remove-Item 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\PersonalizationCSP' -Recurse
# Plain ASCII on purpose (Windows PowerShell 5.1 reads BOM-less files as ANSI).

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$dir = Join-Path $env:WINDIR 'Web\Screen'
$img = Join-Path $dir 'black.png'
$b = New-Object System.Drawing.Bitmap 3840, 2160
$g = [System.Drawing.Graphics]::FromImage($b)
$g.Clear([System.Drawing.Color]::Black)
$b.Save($img, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $b.Dispose()
Write-Host "[img]  $img"

$k = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\PersonalizationCSP'
New-Item -Path $k -Force | Out-Null
Set-ItemProperty $k -Name LockScreenImagePath   -Value $img -Type String
Set-ItemProperty $k -Name LockScreenImageUrl    -Value $img -Type String
Set-ItemProperty $k -Name LockScreenImageStatus -Value 1    -Type DWord
Write-Host "[reg]  $k"
Get-ItemProperty $k | Select-Object LockScreenImagePath, LockScreenImageUrl, LockScreenImageStatus | Format-List
