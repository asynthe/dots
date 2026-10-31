_: {
  flake.modules.nixos.gaming-mode =
    { lib, pkgs, ... }:
    let
      gaming-mode = pkgs.writeShellApplication {
        name = "gaming-mode";
        runtimeInputs = [ pkgs.procps ];
        # .zprofile reads the flag after Hyprland exits, runs steam-gamescope, then starts Hyprland again.
        text = ''
          echo gaming >"$XDG_RUNTIME_DIR/session-next"
          if pgrep -x steam >/dev/null; then
            steam -shutdown
            for _ in $(seq 30); do
              pgrep -x steam >/dev/null || break
              sleep 0.5
            done
          fi
          exec uwsm stop
        '';
      };
    in
    {
      # Deck UI; its Power > Exit quits Steam, which ends the session and returns to Hyprland.
      programs.steam.gamescopeSession.steamArgs = [
        "-gamepadui"
        "-pipewire-dmabuf"
      ];

      environment.systemPackages = [
        gaming-mode
        (pkgs.makeDesktopItem {
          name = "gaming-mode";
          desktopName = "Gaming Mode";
          comment = "Leave Hyprland for the Steam Deck interface";
          exec = lib.getExe gaming-mode;
          icon = "steam";
          categories = [ "Game" ];
        })
      ];
    };
}
