# Windows

Notes for the Windows 11 install that replaced NixOS on `p1` (Dec 2026).
Rule of thumb: install programs with **winget**, and record them in `packages.json`.

## One repo, two systems

Windows is the daily driver now, but NixOS stays fully buildable: nothing done for Windows
may change how the NixOS side behaves.

| Path | Used by | Rule |
|---|---|---|
| `flake.nix`, `nix/`, `scripts/setup/`, `scripts/hypr`, `scripts/scroll`, `gentoo/` | NixOS / Linux | don't edit for Windows |
| `config/<app>` (Linux-only apps: hypr, scroll, quickshell, uwsm, mako, fuzzel, ...) | NixOS | don't edit for Windows; a Windows counterpart gets its own folder under `windows/config/` |
| `config/<app>` (cross-platform: nvim, wezterm, yazi, firefox, atuin, starship, ...) | both | Windows changes must be OS-conditional or Linux-inert, e.g. `is_windows` in wezterm, `vim.fn.has('win32')` in nvim, prefs Linux ignores in firefox |
| `windows/` | Windows | everything Windows-only: notes, `packages.json`, `link.ps1`, scripts, `windows/config/<app>` |

- `link.ps1` is the Windows counterpart of `scripts/setup/setup.sh`: it links `config/<app>`
  (shared) or `windows/config/<app>` (Windows-only) into the Windows paths.
- If a shared config would need so many Windows conditionals that it gets messy, make a
  Windows variant in `windows/config/<app>` instead of bending the shared one.
- Before committing, check `git diff -- nix config scripts`: anything there must still be
  right on NixOS.

## Files

| File | What it does |
|---|---|
| `packages.json` | winget package list (`winget import` format) |
| `tweaks.md` | plain-language notes: NixOS icon, square corners, Caps Lock = Ctrl, Copilot key = Hermes |
| `powertoys/keyboard.json` | PowerToys Keyboard Manager map: Caps Lock -> Ctrl, Copilot key -> Hermes |
| `hermes-toggle/` | Copilot key helper (show/minimize Hermes) and Hermes at login; `build.ps1` compiles and registers it |
| `link.ps1` | symlinks dots configs into place (wezterm, nvim-win, sioyek, PowerShell profile, PowerToys Keyboard Manager) |
| `firefox.ps1` | Firefox profiles from `config\firefox\profiles.txt` (shared with Linux), their user.js, desktop shortcuts with hotkeys, arkenfox + policies in the install folder |
| `lockscreen-black.ps1` | (admin) forces a black lock screen machine-wide, boot screen included |
| `sioyek.ps1` | registers Sioyek as a PDF app and opens Settings to make it the default |
| `shortcuts.ps1` | NixOS + PowerShell desktop/taskbar shortcuts (WezTerm) with the icons below |
| `bin/` | small `.cmd` launchers (`pass-nvim.cmd`) |
| `config/` | Windows-only configs (`nvim-win`, `sioyek`) |
| `../assets/icons/` | shared with the other systems: `nixos.ico` flat snowflake in NixOS light blue `#7EBAE4` (from `nixos.svg`, Simple Icons), `pwsh.ico` the PowerShell 7 dark icon |

## Programs (winget)

Install everything on a fresh machine:

```powershell
winget import -i windows\packages.json --accept-package-agreements --accept-source-agreements
```

Add a program: `winget search <name>`, `winget install --id <Id> -e`, then add the Id to
`packages.json`. Check what's installed: `winget list`. Update all: `winget upgrade --all`.

| Program | winget Id | Notes |
|---|---|---|
| Git | `Git.Git` | Git for Windows + Git Bash |
| PowerShell 7 | `Microsoft.PowerShell` | |
| Windows Terminal | `Microsoft.WindowsTerminal` | |
| WezTerm | `wez.wezterm` | config: `config\wezterm` via `link.ps1` |
| JetBrainsMono Nerd Font | `DEVCOM.JetBrainsMonoNerdFont` | |
| IosevkaTerm Nerd Font | not winget: `IosevkaTerm.zip` from github.com/ryanoasis/nerd-fonts releases, all `.ttf` installed per user | shows as "IosevkaTerm NF"; Notepad font |
| Yazi | `sxyazi.yazi` | file manager |
| Neovim | `Neovim.Neovim` | config `config\nvim` not linked yet (Windows path: `%LOCALAPPDATA%\nvim`) |
| nvim-win (NvChad IDE + notes) | - | `windows\config\nvim-win`, linked to `%LOCALAPPDATA%\nvim-win`; run `nvw` (sets `NVIM_APPNAME`). Separate from `config\nvim`; see its README |
| ImageMagick | `ImageMagick.ImageMagick.Q16` | `magick` for snacks.nvim images in nvim-win |
| Android platform-tools | `Google.PlatformTools` | `adb`, `fastboot` |
| GnuPG | `GnuPG.GnuPG` | native gpg; keyring in `%APPDATA%\gnupg` |
| gopass | `gopass.gopass` | `pass`-compatible CLI, aliased to `pass` (see Passwords) |
| Claude | `Anthropic.Claude` | desktop app |
| Claude Code | `Anthropic.ClaudeCode` | CLI |
| Firefox | `Mozilla.Firefox` | |
| Mullvad VPN | `MullvadVPN.MullvadVPN` | turn on *Local network sharing* or LAN/ssh to the server breaks |
| TranslucentTB | `CharlesMilette.TranslucentTB` | |
| Steam | `Valve.Steam` | |
| Minecraft Launcher | `Mojang.MinecraftLauncher` | Java and Bedrock |
| Prism Launcher | `PrismLauncher.PrismLauncher` | Minecraft Java with mods, separate instances |
| PlayStation Accessories | `PlayStation.PlayStationAccessories` | |
| MusicBee | `9P4CLT2RJ1RS` | **msstore** source, not in the community repo |
| TIDAL | `9NNCB5BS59PH` | **msstore**; the winget `TIDALMusicAS.TIDAL` installer hash was broken (Dec 2026) |
| Spotify | `Spotify.Spotify` | |
| Discord | `Discord.Discord` | |
| qBittorrent | `qBittorrent.qBittorrent` | |
| WinRAR | `RARLab.WinRAR` | license `rarreg.key` |
| PeaZip | `Giorgiotani.Peazip` | |
| WizTree | `AntibodySoftware.WizTree` | disk usage |
| Sioyek | `ahrm.sioyek` | default PDF viewer (`sioyek.ps1`); keys shared with Linux in `config\sioyek`, prefs in `windows\config\sioyek` |
| Typst | `Typst.Typst` | live preview: `typst watch book.typ --open sioyek` |
| PowerToys | `Microsoft.PowerToys` | Keyboard Manager: Caps Lock -> Ctrl, Copilot key -> Hermes (see `tweaks.md`) |
| Lenovo System Update | `Lenovo.SystemUpdate` | drivers + BIOS for this exact P1 (21KV); Intel Arc driver was May 2026 when display-power crashes (0x19C) showed up |
| Windhawk | `RamenSoftware.Windhawk` | mod "Disable rounded corners in Windows 11" (square window corners) |
| Hermes Agent + Desktop | not winget: `iex (irm https://hermesagent.com/install.ps1)` | `%LOCALAPPDATA%\hermes`, first run `hermes setup`; Copilot key opens it |
| age | `FiloSottile.age` | for `auth/decrypt` |
| fzf, ripgrep, fd | `junegunn.fzf`, `BurntSushi.ripgrep.MSVC`, `sharkdp.fd` | nvim pickers |
| tree-sitter CLI, gcc | `tree-sitter.tree-sitter-cli`, `BrechtSanders.WinLibs.POSIX.UCRT` | nvim-treesitter builds parsers with gcc (nvim-win sets `CC=gcc`, else it looks for MSVC `cl.exe`) |

Firefox (not LibreWolf) is the browser: arkenfox loads through `mozilla.cfg` autoconfig and the
four profiles link `user.js` from dots (`firefox.ps1`). Tried and removed: komorebi + whkd (tiling).

Not managed by winget (vendor/OEM, came with the machine or the driver):
NVIDIA App + driver, Lenovo Vantage, Realtek Audio Control, TrackPoint.

## System settings

- **Developer Mode on** (Settings > System > For developers): lets normal users create
  symlinks. Needed by `link.ps1`, git repos with symlinks, and Git Bash
  (`MSYS=winsymlinks:nativestrict`).
- **Long paths on** (`LongPathsEnabled=1`, was already on).
- **Lock / sign-in screen: plain black.** Image `~\Pictures\black.png` (3840x2160 black PNG),
  set via WinRT `Windows.System.UserProfile.LockScreen.SetImageFileAsync` from Windows
  PowerShell 5.1. Spotlight, its overlay and lock screen tips are off
  (`HKCU\...\ContentDeliveryManager`: `RotatingLockScreenEnabled`, `RotatingLockScreenOverlayEnabled`,
  `SubscribedContent-338387Enabled` = 0). The sign-in screen reuses the lock screen picture.
  For the boot / pre-sign-in screen too, run `lockscreen-black.ps1` as admin: it writes
  `C:\Windows\Web\Screen\black.png` and sets `HKLM\...\PersonalizationCSP` (machine-wide; this
  also greys out the lock screen picture option in Settings). Undo instructions are in the script.
- **Power plan:** Ultimate Performance. On AC: no sleep, no hibernate, lid close = sleep.
- **Square window corners:** Windhawk mod `disable-rounded-corners` (m417z, based on valinet's
  Win11DisableRoundedCorners). It hooks dwm.exe at runtime: add `dwm.exe` to Windhawk > Settings >
  Advanced > process inclusion list, or it silently does nothing. Not valinet's .exe itself: that
  permanently patches System32\uDWM.dll, was last released 2021 for build 22000, and every Windows
  update reverts it (a bad patch can mean a black screen). Mod off = round corners back.
- **Lid = locked:** lid close sleeps on AC and battery (`powercfg /qh SCHEME_CURRENT SUB_BUTTONS
  LIDACTION`, hidden in this plan) and waking always asks for sign-in: `CONSOLELOCK` = 1 and
  `HKCU:\Control Panel\Desktop` `DelayLockInterval` = 0 (Settings > Accounts > Sign-in options >
  "If you've been away..." = Every time; it was 15 min, so a quick reopen skipped the password).
  On battery: sleep after 3 min.

## Git

Repos copied from Linux need these to behave (set globally):

```powershell
git config --global user.name asynthe
git config --global user.email asynthe@p1
git config --global core.longpaths true   # some repos have paths > 260 chars
git config --global core.fileMode false   # Windows has no exec bit; else every script shows modified
git config --global core.autocrlf false   # keep LF, no CRLF churn
```

Linux-made repos also had `core.filemode = true` in their own `.git/config`, which overrides the
global setting: run `git config core.filemode false` inside each one.
Moved worktrees (`.claude/worktrees/*`) still point at `/home/meow/...`: fix with
`git -C <main repo> worktree repair <worktree paths...>`.

## Passwords (pass store, native)

Same store as NixOS (`auth/pass`, 221 entries, encrypted to GPG key `4F6F...3C7B`), used from
PowerShell with **gopass** (native, no WSL). `pass` is an alias for `gopass` in the profile.

```powershell
[Environment]::SetEnvironmentVariable('PASSWORD_STORE_DIR', "$HOME\Desktop\git\auth\pass", 'User')
gpg --import $HOME\Desktop\git\auth\gpg\private.asc      # from auth/decrypt
'4F6F3716FE534A6CE53630CCB80D1794285B3C7B:6:' | gpg --import-ownertrust
pass ls                    # tree
pass show -c email/x       # copy to clipboard (cleared after 45s)
pass show email/x          # print
```

`pass edit` opens nvim right in the terminal. `EDITOR=nvim` is a user env var; the `pass`
function in the PowerShell profile swaps it for `windows\bin\pass-nvim.cmd` during gopass calls:
nvim with no swap, shada, undo or backup files, so the decrypted temp file leaves no copies
behind. It's a `.cmd` because gopass on Windows runs `$EDITOR` as a single executable and
won't split flags out of it. Without a terminal, gopass refuses to start the editor.

The passphrase is asked by GnuPG's pinentry window on first decrypt, then cached by gpg-agent.
Git Bash ships its own gpg with a separate keyring (`~/.gnupg`); use the native one
(`C:\Program Files\GnuPG\bin`) for pass/gopass.

## SSH / home server

OpenSSH client is built in (`ssh`, `scp`; no `rsync`). Key lives in `~\.ssh\` (never in this repo).
`~\.ssh\config`:

```
Host github.com gitlab.com
    User git
    IdentityFile ~/.ssh/p1
    IdentitiesOnly yes

Host sarten
    HostName 192.168.1.135
    User asynthe
    IdentityFile ~/.ssh/p1
    IdentitiesOnly yes
```

Windows OpenSSH rejects keys other users can read:
`icacls $HOME\.ssh\p1 /inheritance:r /grant:r "${env:USERNAME}:(R,W)"`.
GitHub/GitLab host keys go in `known_hosts` once (without them every ssh git call fails
"Host key verification failed"). Windows' `ssh-keyscan` is too old for GitHub's key exchange,
so take GitHub's from `https://api.github.com/meta` and check both against the fingerprints
each site publishes. The `check_repo` prompt summary depends on this.
The server's login shell is zsh; to run a bash script over ssh from PowerShell, strip CRLF:
`... | ssh sarten "tr -d '\r' | bash -s"`.

## Work vs personal

- **Personal / everyday: Windows native.** PowerShell + Claude Code (personal profile,
  `C:\Users\meow\.claude`), data in `Desktop\{ben,archive,git}`, passwords with gopass.
- **Work: WSL (NixOS-WSL) only.** Repos live in WSL `~/git/work-asi` and `~/git/work-unique`
  (ext4, much faster than `/mnt/c` for node_modules-sized trees); open a NixOS WezTerm tab and run
  Claude there (work profile). There are no work copies on the Windows side; the full original
  backup stays on the server (`/srv/backup/p1/home/git`). WSL `~/git` holds only work repos:
  dots and personal repos live on the Windows side (reach them from WSL via `/mnt/c/Users/meow/Desktop/git`).
- WSL has no gpg/pass: for a work secret use `pass show -c work/<x>` on Windows and paste.

## Data layout

Restored from the server backup (`/srv/backup/p1/home`, `/backup-p1`) in Dec 2026:

```
Desktop\
  ben\        personal files
  git\        repos (same layout as ~/git on NixOS)
  archive\    music, vn, media, knowledge, wallpaper, pics_camera, roms, games
```

Games were copied without their Wine `prefix\` folders; each game keeps its `installer\`.
Tip: copy lots of files over ssh with `tar` piped into **Git Bash's GNU tar**; Windows'
built-in `tar.exe` drops Japanese and emoji filenames.
