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

Clone this repository with the next commands, make sure `git-lfs` is installed to pull the wallpapers.
```bash
git lfs install
git clone https://github.com/asynthe/dots.git
# or https://gitlab.com/asynthe/dots.git
```

## Layout

| path | what |
| --- | --- |
| `flake.nix`, `nix/` | NixOS system, dendritic flake-parts |
| `config/` | dotfiles, symlinked into `~/.config` by `scripts/setup/setup.sh` |
| `scripts/` | `setup/` (bootstrap.sh, setup.sh for NixOS and other Linux, sync_repos.sh), `gentoo/`, Hyprland helpers, backups |
| `gentoo/` | Gentoo `make.conf`, used by `scripts/gentoo/gentoo.sh` (the rest is in tag `gentoo-p1-2026-10`) |
| `secrets/` | sops-encrypted, age key from `~/git/auth` |

## Install

```sh
nix run nixpkgs#git -- clone https://gitlab.com/asynthe/dots.git ~/git/dots
sudo nixos-rebuild switch --flake ~/git/dots#p1
~/git/dots/scripts/setup/bootstrap.sh --apply
```

After that, `nh os switch` rebuilds, `nix fmt` formats and `nix flake check`
verifies.

Other Linux: clone the same way (with the distro's git), skip the
`nixos-rebuild` line, and run `bootstrap.sh --apply`. `setup.sh` detects that
it isn't on NixOS and also writes the Firefox policies under `/etc`. On Gentoo,
`scripts/gentoo/gentoo.sh` handles portage, kernel and tuning.

## My current setup

| Device            | OS               |
| ----------------- | ---------------- |
| Thinkpad P1 Gen 7 | NixOS            |


*Resources*
- [Nice collection of ASCII art](https://steamcommunity.com/sharedfiles/filedetails/?id=3079007278)
- <https://github.com/43PR/dotfiles>

*Thanks*
- SCL: TX-02 Font
