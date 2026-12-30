> **NOTE**
>
> I'm always updating this repository as it is my current system.

```
 ⠀⣴⣿⣦⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⣼⣿⣿⣿⣷⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⣼⣿⣿⣿⣿⣿⣿⣿⣦⣄⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣷⣶⣤⣤⣶⣶⣿⣿⡗
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠟
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠃⠀⠀
⣿⣿⡇⠜⠙⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿ ⠀
⣿⣿⣿⣶⣿⣿⣿⣿⣿⠋⡹⠙⣿⣿⣿⡇⠀⠀
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣷⣶⣾⣿⣿⠛⠀⠀⠀⠀⠀
⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡟⠛⠁⠀⠀⠀⠀⠀⠀
⣿⣿⡿⠻⠿⠿⠿⠿⠛⠹⠑
⠟
```
*asynthe's system flake*, 2026

Clone this repository:
```bash
git clone https://github.com/asynthe/dots.git
# or https://gitlab.com/asynthe/dots.git
```

## Layout

| path | what |
| --- | --- |
| `flake.nix`, `nix/` | NixOS hosts, dendritic flake-parts: `hosts/` pick `modules/profiles/`, profiles bundle aspects (`modules/<area>/`) |
| `config/` | dotfiles, symlinked into `~/.config` by `scripts/setup/setup.sh`; Firefox profiles for every system in `config/firefox/profiles.txt` |
| `assets/` | shared by every system: `ascii/`, `icons/` (app icons used in place), `wallpaper/` (list with previews in its README), `img/` (README pictures); `fonts.zip` and `cursors.zip` are sets that `setup.sh` unpacks into `~/.local/share` on Linux |
| `scripts/` | `setup/` (bootstrap.sh, setup.sh for NixOS and other Linux, sync_repos.sh), `gentoo/`, Hyprland helpers, backups |
| `gentoo/` | Gentoo `make.conf`, used by `scripts/gentoo/gentoo.sh` (the rest is in tag `gentoo-p1-2026-10`) |
| `secrets/` | sops-encrypted, age key from `~/git/auth` |
| `windows/` | Windows 11: winget `packages.json`, `link.ps1` (links `config/` into Windows paths), notes and rules in `windows/README.md` |

## Install

```sh
nix run nixpkgs#git -- clone https://gitlab.com/asynthe/dots.git ~/git/dots
sudo nixos-rebuild switch --flake ~/git/dots#p1
~/git/dots/scripts/setup/bootstrap.sh --apply
```

After that, `nh os switch` rebuilds, `nix fmt` formats and `nix flake check`
verifies.

NixOS-WSL (`p1-wsl`): the repo stays on the Windows side. Link the shell configs first:
the switch makes zsh the login shell, and zsh's direnv hook lives in `config/zsh`.

```sh
/mnt/c/Users/meow/Desktop/git/dots/scripts/setup/setup.sh --apply   # shell configs, ~/git/dots link
sudo nixos-rebuild switch --flake /mnt/c/Users/meow/Desktop/git/dots#p1-wsl
```

The hostname becomes `p1-wsl` after WSL restarts (`wsl --shutdown`); until then use `nh os switch -H p1-wsl`.

Other Linux: clone the same way (with the distro's git), skip the
`nixos-rebuild` line, and run `bootstrap.sh --apply`. `setup.sh` detects that
it isn't on NixOS and also writes the Firefox policies under `/etc`. On Gentoo,
`scripts/gentoo/gentoo.sh` handles portage, kernel and tuning.

Windows: `winget import -i windows\packages.json`, then `pwsh -File windows\link.ps1`
and `pwsh -File windows\firefox.ps1 -Apply`. See `windows/README.md`.

## My current setup

| Host     | What |
| -------- | ---- |
| `p1`     | Thinkpad P1 Gen 7, NixOS on the 8 TB disk: encrypted, impermanent, secure boot. Not installed now; stays buildable |
| Windows  | Windows 11 on the same disk today: personal, daily driver (`windows/`) |
| `p1-wsl` | NixOS-WSL inside that Windows: work |


*Resources*
- [Nice collection of ASCII art](https://steamcommunity.com/sharedfiles/filedetails/?id=3079007278)
- <https://github.com/43PR/dotfiles>

*Thanks*
- SCL: TX-02 Font
