{ config, ... }:
{
  # Every host: nix, shell and editor tooling.
  flake.modules.nixos.profile-core = {
    imports = with config.flake.modules.nixos; [
      core
      cli
      git
      neovim
      nh
      atuin
      nix-ld
    ];
  };
}
