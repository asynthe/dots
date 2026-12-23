# Firefox profiles on Windows (the same list as Linux, config\firefox\profiles.txt),
# each with a desktop shortcut and a hotkey.
#   pwsh -File windows\firefox.ps1          dry run
#   pwsh -File windows\firefox.ps1 -Apply   do it
# Use pwsh (7), not Windows PowerShell 5.1: 5.1 asks for admin to make the
# user.js symlinks even with Developer Mode on.
# Close Firefox first: it rewrites profiles.ini on exit and would drop new profiles.
# Profiles that exist are kept as they are; only missing ones are created.
# Plain ASCII on purpose (Windows PowerShell 5.1 reads BOM-less files as ANSI).

param([switch]$Apply)

$ErrorActionPreference = 'Stop'
$dots = Split-Path -Parent $PSScriptRoot

# config\firefox\profiles.txt: name, user.js, hotkey ('-' for none). One hotkey per shortcut.
$profiles = @(
    Get-Content -LiteralPath (Join-Path $dots 'config\firefox\profiles.txt') |
        Where-Object { $_ -notmatch '^\s*(#|$)' } |
        ForEach-Object {
            $name, $js, $key = -split $_
            @{ Name = $name; Js = $js; Key = $(if ($key -eq '-') { '' } else { $key }) }
        }
)

$ffRoot = Join-Path $env:APPDATA 'Mozilla\Firefox'
$ini = Join-Path $ffRoot 'profiles.ini'
$menu = Join-Path ([Environment]::GetFolderPath('Programs')) 'Firefox profiles'

$firefox = @(
    "$env:ProgramFiles\Mozilla Firefox\firefox.exe"
    "${env:ProgramFiles(x86)}\Mozilla Firefox\firefox.exe"
    "$env:LOCALAPPDATA\Mozilla Firefox\firefox.exe"
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $firefox) { throw 'firefox.exe not found (winget install --id Mozilla.Firefox -e)' }

function Say([string]$tag, [string]$msg) {
    if (-not $Apply -and $tag -ne 'ok') { $tag = "would $tag" }
    Write-Host ("[{0}] {1}" -f $tag, $msg)
}

# profiles.ini -> @{ name = full path }
function Get-FfProfiles {
    $map = @{}
    if (-not (Test-Path -LiteralPath $ini)) { return $map }
    $cur = $null
    foreach ($line in Get-Content -LiteralPath $ini) {
        if ($line -match '^\[') {
            if ($cur -and $cur.Name -and $cur.Path) { $map[$cur.Name] = $cur }
            $cur = @{ Rel = $true }
        } elseif ($cur -and $line -match '^(Name|Path|IsRelative)=(.*)$') {
            switch ($Matches[1]) {
                'Name' { $cur.Name = $Matches[2] }
                'Path' { $cur.Path = $Matches[2] }
                'IsRelative' { $cur.Rel = $Matches[2] -eq '1' }
            }
        }
    }
    if ($cur -and $cur.Name -and $cur.Path) { $map[$cur.Name] = $cur }
    $out = @{}
    foreach ($k in $map.Keys) {
        $p = $map[$k].Path -replace '/', '\'
        $out[$k] = if ($map[$k].Rel) { Join-Path $ffRoot $p } else { $p }
    }
    return $out
}

# Only creating a profile needs Firefox closed; links and shortcuts don't.
$have = Get-FfProfiles
$missing = @($profiles | Where-Object { -not $have.ContainsKey($_.Name) })
if ($missing -and (Get-Process firefox -ErrorAction SilentlyContinue)) {
    $msg = "Firefox is running: close it (all windows) to create $($missing.Name -join ', ')."
    if ($Apply) { throw $msg }
    Write-Host "[!] $msg"
}

# -- profiles ------------------------------------------------------------------
Write-Host '-- profiles'
foreach ($p in $profiles) {
    if ($have.ContainsKey($p.Name)) { Say 'ok' "$($p.Name): $($have[$p.Name])"; continue }
    $dir = Join-Path $ffRoot "Profiles\$($p.Name)"
    Say 'create' "$($p.Name): $dir"
    if ($Apply) {
        Start-Process -FilePath $firefox -ArgumentList '-CreateProfile', "`"$($p.Name) $dir`"" -Wait
    }
}
$have = Get-FfProfiles

# -- user.js -> config/firefox/{clean,keep}.js -----------------------------------
Write-Host '-- user.js'
foreach ($p in $profiles) {
    $dir = $have[$p.Name]
    $target = Join-Path $dots "config\firefox\$($p.Js)"
    if (-not $dir) { Say 'link' "$($p.Name)\user.js -> $($p.Js) (after the profile exists)"; continue }
    $link = Join-Path $dir 'user.js'
    $item = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
    if ($item -and $item.LinkType -eq 'SymbolicLink' -and @($item.Target)[0] -eq $target) {
        Say 'ok' "$($p.Name)\user.js -> $($p.Js)"; continue
    }
    if ($item) {
        Say 'bak' "$link -> user.js.bak"
        if ($Apply) {
            if ($item.LinkType) { $item.Delete() } else { Move-Item -LiteralPath $link -Destination "$link.bak" -Force }
        }
    }
    Say 'link' "$($p.Name)\user.js -> $($p.Js)"
    if ($Apply) { New-Item -ItemType SymbolicLink -Path $link -Target $target | Out-Null }
}

# -- desktop shortcuts, with the hotkeys --------------------------------------------
Write-Host '-- shortcuts'
$shell = New-Object -ComObject WScript.Shell
$desktop = [Environment]::GetFolderPath('Desktop')
foreach ($p in $profiles) {
    $lnk = Join-Path $desktop "Firefox $($p.Name).lnk"
    Say 'write' ("$lnk" + $(if ($p.Key) { "  ($($p.Key))" }))
    if (-not $Apply) { continue }
    $s = $shell.CreateShortcut($lnk)
    $s.TargetPath = $firefox
    $s.Arguments = "-P $($p.Name)"
    $s.WorkingDirectory = Split-Path -Parent $firefox
    $s.IconLocation = "$firefox,0"
    $s.Hotkey = $p.Key
    $s.Description = "Firefox, profile $($p.Name)"
    $s.Save()
}
# Older versions of this script put them in a Start Menu folder.
if (Test-Path -LiteralPath $menu) {
    Say 'rm' $menu
    if ($Apply) { Remove-Item -LiteralPath $menu -Recurse -Force }
}

# -- install folder: add-ons (policies.json), arkenfox + common.cfg (autoconfig) ----
# What nix/modules/desktop/firefox.nix does on NixOS. Applies to every profile;
# each profile's user.js (keep.js / clean.js) still wins over these defaults.
# Writing into Program Files needs admin: -Apply asks once (UAC) when a file changed.
Write-Host '-- install folder'
$install = Split-Path -Parent $firefox
$stage = Join-Path $env:TEMP 'dots-firefox'
New-Item -ItemType Directory -Force $stage | Out-Null
$utf8 = New-Object System.Text.UTF8Encoding $false

$addons = [ordered]@{}
foreach ($line in Get-Content -LiteralPath (Join-Path $dots 'config\firefox\addons.txt')) {
    $t = $line.Trim()
    if (-not $t -or $t.StartsWith('#')) { continue }
    $id, $slug = -split $t
    $addons[$id] = [ordered]@{
        installation_mode = 'force_installed'
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/$slug/latest.xpi"
    }
}
$files = [ordered]@{}
$files['distribution\policies.json'] = ([ordered]@{ policies = [ordered]@{
            ExtensionSettings = $addons
            SearchEngines = @{ Default = 'DuckDuckGo' } } } | ConvertTo-Json -Depth 6) + "`n"
$files['defaults\pref\autoconfig.js'] = "pref(`"general.config.filename`", `"mozilla.cfg`");`n" +
    "pref(`"general.config.obscure_value`", 0);`n"
try {
    # Same as nixpkgs' arkenfox-userjs user.cfg: user_pref -> defaultPref, so
    # user.js and settings you change by hand still win.
    $tag = (Invoke-RestMethod 'https://api.github.com/repos/arkenfox/user.js/releases/latest').tag_name
    $ark = (Invoke-WebRequest "https://raw.githubusercontent.com/arkenfox/user.js/$tag/user.js").Content
    $files['mozilla.cfg'] = "// windows/firefox.ps1: arkenfox $tag + config/firefox/common.cfg (first line is skipped)`n" +
        ($ark -replace '(?m)^user_pref\(', 'defaultPref(') + "`n" +
        (Get-Content -Raw -LiteralPath (Join-Path $dots 'config\firefox\common.cfg'))
    Write-Host "[ok] arkenfox $tag"
} catch { Write-Host "[!] arkenfox download failed, mozilla.cfg skipped: $($_.Exception.Message)" }
Write-Host "[ok] $($addons.Count) add-ons from config\firefox\addons.txt"

$changed = @()
foreach ($rel in $files.Keys) {
    $dst = Join-Path $install $rel
    $src = Join-Path $stage ($rel -replace '\\', '_')
    [IO.File]::WriteAllText($src, ($files[$rel] -replace "`r`n", "`n"), $utf8)
    if ((Test-Path -LiteralPath $dst) -and (Get-FileHash $dst).Hash -eq (Get-FileHash $src).Hash) {
        Say 'ok' $dst; continue
    }
    Say 'write' $dst
    $changed += "New-Item -ItemType Directory -Force '$(Split-Path -Parent $dst)' | Out-Null; Copy-Item -LiteralPath '$src' -Destination '$dst' -Force"
}
if ($Apply -and $changed) {
    $job = Join-Path $stage 'install.ps1'
    Set-Content -LiteralPath $job -Value ($changed + "Write-Host 'done'") -Encoding ascii
    Write-Host '[!] UAC prompt: allow it to write into the Firefox folder'
    $p = Start-Process -FilePath (Get-Process -Id $PID).Path -Verb RunAs -Wait -PassThru `
        -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$job`""
    if ($p.ExitCode) { throw "install step failed (exit $($p.ExitCode))" }
    Write-Host '[ok] restart Firefox (every profile) to pick it up'
}

if (-not $Apply) { Write-Host "`nDry run: re-run with -Apply." }
