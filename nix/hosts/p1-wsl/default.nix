{ config, ... }:
{
  # NixOS-WSL on p1's Windows 11, built from the Windows checkout:
  #   sudo nixos-rebuild switch --flake /mnt/c/Users/meow/Desktop/git/dots#p1-wsl   (first time; then `nh os switch`)
  flake.modules.nixos.host-p1-wsl = {
    imports = with config.flake.modules.nixos; [
      profile-core
      profile-wsl
      profile-work
    ];

    system.stateVersion = "26.11";
    time.timeZone = "America/Santiago";

    sys.flake = "/mnt/c/Users/meow/Desktop/git/dots";
  };
}
