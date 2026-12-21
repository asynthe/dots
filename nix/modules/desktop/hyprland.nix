_: {
  flake.modules.nixos.hyprland =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.sys.wallpaper;
    in
    {
      options.sys.wallpaper = {
        rotate = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Fade to a random wallpaper from the ALT W picker's folder on a timer";
        };
        every = lib.mkOption {
          type = lib.types.str;
          default = "3min";
          description = "How often the wallpaper changes (systemd time span)";
        };
      };

      config = {
        programs.hyprland = {
          enable = true;
          withUWSM = true;
        };

        systemd.packages = [ pkgs.hyprpolkitagent ];
        systemd.user.services.hyprpolkitagent.wantedBy = [ "graphical-session.target" ];

        # scripts/hypr/wallpaper.sh --next. Pause with `systemctl --user stop wallpaper-rotate.timer`
        # (back at the next login). Runs inside the Hyprland session only: uwsm hands it
        # WAYLAND_DISPLAY through graphical-session.target, which awww needs.
        systemd.user.services.wallpaper-rotate = lib.mkIf cfg.rotate {
          description = "Next wallpaper (awww, fade)";
          partOf = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          path = with pkgs; [
            awww
            coreutils
            findutils
            gnugrep
            jq
            util-linux # flock
          ];
          serviceConfig = {
            Type = "oneshot";
            ExecStart = "${config.sys.flake}/scripts/hypr/wallpaper.sh --next";
          };
        };
        systemd.user.timers.wallpaper-rotate = lib.mkIf cfg.rotate {
          description = "Change the wallpaper every ${cfg.every}";
          wantedBy = [ "graphical-session.target" ];
          partOf = [ "graphical-session.target" ];
          # One shot, 3 min after the timer starts. wallpaper.sh restarts the timer after every
          # change (its own or an ALT W pick), which is what makes it repeat; OnUnitActiveSec
          # would count from the last timer run and ignore a manual pick.
          timerConfig = {
            OnActiveSec = cfg.every;
          };
        };

        environment.systemPackages = with pkgs; [

          brightnessctl
          fuzzel
          rofi
          walker
          elephant
          gromit-mpx
          hypridle
          hyprshot
          mako
          libnotify
          playerctl
          ripdrag
          socat
          wl-clipboard

          awww
          waypaper
          linux-wallpaperengine
          ffmpeg-full # the same package base/cli.nix installs: one ffmpeg, no buildEnv collision

          hyprpolkitagent
          adw-gtk3
        ];
      };
    };
}
