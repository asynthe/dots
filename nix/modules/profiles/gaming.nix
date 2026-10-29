{ config, ... }:
{
  # Steam, Wine and native games.
  flake.modules.nixos.profile-gaming = {
    imports = with config.flake.modules.nixos; [
      steam
      wine
      ntsync
      lutris
      osu-lazer
      stepmania
      uzdoom
    ];
  };
}
