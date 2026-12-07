{
  flake.modules.nixos.steam =
    { pkgs, ... }:
    {
      programs.steam.enable = true;
      # Remote Play, dedicated servers and LAN game transfers stay closed: they listen on
      # every network (campus, cafés). Re-enable the one you need for a session.
      programs.steam.remotePlay.openFirewall = false;
      programs.steam.dedicatedServer.openFirewall = false;
      programs.steam.localNetworkGameTransfers.openFirewall = false;
      programs.steam.gamescopeSession.enable = true;
      hardware.graphics.enable32Bit = true;

      environment.systemPackages = with pkgs; [
        gamemode
        protontricks
        protonup-ng
      ];
    };
}
