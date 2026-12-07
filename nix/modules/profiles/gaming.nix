{ config, ... }:
{
  # Steam, Wine and native games.
  flake.modules.nixos.profile-gaming = {
    imports = with config.flake.modules.nixos; [
      steam
      #gaming-mode
      wine
      ntsync
      #lutris
      #osu-lazer
      stepmania
      #uzdoom # the Doom WADs in ~/archive/games run their bundled gzdoom.exe under Wine
    ];
  };
}
