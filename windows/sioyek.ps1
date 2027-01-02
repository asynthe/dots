# Registers Sioyek as a PDF app for the current user (winget's build is portable, so it
# isn't listed otherwise) and fixes its PATH, then opens Settings. Windows only lets you pick the default by
# hand there: .pdf -> Sioyek.
$ErrorActionPreference = 'Stop'
$winget = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet'
$exe = (Get-ChildItem "$winget\Packages\ahrm.sioyek_*\*\sioyek.exe" | Select-Object -First 1).FullName
if (-not $exe) { throw "sioyek not found: winget install --id ahrm.sioyek -e" }

# winget's Links\sioyek.exe can't find its Qt DLLs ("Qt5Gui.dll was not found") when another
# program starts it, so the real folder goes first on the user PATH.
$dir = Split-Path -Parent $exe
$env_key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment')
$raw = $env_key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
$env_key.Close()
if (($raw -split ';') -notcontains $dir) {
    Set-ItemProperty 'HKCU:\Environment' -Name Path -Value "$dir;$raw" -Type ExpandString
    [Environment]::SetEnvironmentVariable('_dots_refresh', $null, 'User')   # broadcasts the change
}

function Set-RegValue($key, $name, $value) {
    if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
    Set-ItemProperty -Path $key -Name $name -Value $value
}

$class = 'HKCU:\Software\Classes\Sioyek.pdf'
$caps = 'HKCU:\Software\Sioyek\Capabilities'
Set-RegValue $class '(default)' 'PDF document'
Set-RegValue "$class\DefaultIcon" '(default)' "$exe,0"
Set-RegValue "$class\shell\open\command" '(default)' "`"$exe`" `"%1`""
Set-RegValue $caps 'ApplicationName' 'Sioyek'
Set-RegValue $caps 'ApplicationDescription' 'Minimal PDF viewer'
Set-RegValue "$caps\FileAssociations" '.pdf' 'Sioyek.pdf'
Set-RegValue 'HKCU:\Software\RegisteredApplications' 'Sioyek' 'Software\Sioyek\Capabilities'
Set-RegValue 'HKCU:\Software\Classes\.pdf\OpenWithProgids' 'Sioyek.pdf' ''

# tell Explorer that associations changed
Add-Type -Namespace Win32 -Name Shell -MemberDefinition '[DllImport("shell32.dll")] public static extern void SHChangeNotify(int e, uint f, System.IntPtr a, System.IntPtr b);'
[Win32.Shell]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)

Start-Process 'ms-settings:defaultapps?registeredAppUser=Sioyek'
