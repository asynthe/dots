{ config, ... }:
{
  # NixOS-WSL hosts: the WSL system and Windows glue.
  flake.modules.nixos.profile-wsl = {
    imports = with config.flake.modules.nixos; [
      wsl
      windows-open
    ];
  };
}
