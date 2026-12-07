_: {
  flake.modules.nixos.power-profile-ac =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.sys.power;

      # Sets a profile only when the wanted one changes (AC plugged, game started or
      # quit), so a manual `powerprofilesctl set` holds until the next change.
      watch = pkgs.writeShellScript "power-profile-watch" ''
        ppc=${lib.getExe' pkgs.power-profiles-daemon "powerprofilesctl"}
        pgrep=${lib.getExe' pkgs.procps "pgrep"}
        ps=${lib.getExe' pkgs.procps "ps"}

        gaming() {
          # Steam games; younger than 15 s is a shader-replay/installscript helper, not a game.
          for pid in $($pgrep -f "SteamLaunch AppId="); do
            [ "$($ps -o etimes= -p "$pid" | tr -d ' ')" -ge 15 ] 2>/dev/null && return 0
          done
          # Proton games outside Steam too (FootballLife2027's proton.sh): proton waits for the game.
          $pgrep -f "/proton waitforexitandrun " >/dev/null && return 0
          # argv0 only, with or without a Nix wrapper (.foo-wrapped), so `nvim retroarch.nix` doesn't count.
          ${lib.concatMapStrings (name: ''
            $pgrep -f ${lib.escapeShellArg "^([^ ]*/)?[.]?${name}(-wrapped)?( |$)"} >/dev/null && return 0
          '') cfg.gaming.processes}
          return 1
        }

        last=
        while :; do
          want=${cfg.battery}
          for ac in /sys/class/power_supply/*/; do
            [ "$(cat "$ac/type" 2>/dev/null)" = Mains ] || continue
            [ "$(cat "$ac/online" 2>/dev/null)" = 1 ] && want=${cfg.ac}
          done
          gaming && want=${cfg.gaming.profile}

          # On failure (daemon restarting) `last` stays put and the next round retries.
          if [ "$want" != "$last" ] && "$ppc" set "$want"; then
            echo "profile: $want"
            last=$want
          fi
          sleep ${toString cfg.interval}
        done
      '';

      profile = lib.types.enum [
        "power-saver"
        "balanced"
        "performance"
      ];
    in
    {
      options.sys.power = {
        ac = lib.mkOption {
          type = profile;
          default = "performance";
          description = "power-profiles-daemon profile on AC; performance is faster but louder";
        };
        battery = lib.mkOption {
          type = profile;
          default = "balanced";
          description = "power-profiles-daemon profile on battery";
        };
        gaming = {
          profile = lib.mkOption {
            type = profile;
            default = "performance";
            description = "Profile while a game runs, on AC or battery";
          };
          processes = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            example = [ "retroarch" ];
            description = ''
              Program names that count as a game (matched on argv0, Nix wrappers included).
              Steam and Proton games are always detected.
            '';
          };
        };
        interval = lib.mkOption {
          type = lib.types.ints.positive;
          default = 5;
          description = "Seconds between checks";
        };
      };

      config = {
        # intel_pstate only offers performance/powersave governors; the profile sets EPP and the platform profile instead.
        assertions = [
          {
            assertion = config.services.power-profiles-daemon.enable;
            message = "power-profile-ac drives power-profiles-daemon; enable it (laptop aspect).";
          }
        ];

        systemd.services.power-profile-ac = {
          description = "Power profile by AC state and running games (sys.power)";
          # power-profiles-daemon is ordered After=multi-user.target. A target
          # orders itself after every unit it wants, so a plain wantedBy here
          # makes multi-user wait on us while we wait on the daemon: a deadlock
          # that stalls boot short of graphical.target (and uwsm won't start).
          # DefaultDependencies=no drops that implicit ordering; restore the
          # basic/shutdown ones by hand.
          unitConfig.DefaultDependencies = false;
          wantedBy = [ "multi-user.target" ];
          wants = [ "power-profiles-daemon.service" ];
          after = [
            "basic.target"
            "power-profiles-daemon.service"
          ];
          conflicts = [ "shutdown.target" ];
          before = [ "shutdown.target" ];
          serviceConfig = {
            ExecStart = watch;
            Restart = "always";
            RestartSec = 5;
            Nice = 10;
          };
        };
      };
    };
}
