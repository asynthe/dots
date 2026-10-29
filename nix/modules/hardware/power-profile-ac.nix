_: {
  flake.modules.nixos.power-profile-ac =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      apply = pkgs.writeShellScript "power-profile-ac" ''
        for ac in /sys/class/power_supply/*/; do
          [ "$(cat "$ac/type")" = Mains ] || continue
          if [ "$(cat "$ac/online")" = 1 ]; then
            exec ${lib.getExe' pkgs.power-profiles-daemon "powerprofilesctl"} set performance
          fi
        done
        exec ${lib.getExe' pkgs.power-profiles-daemon "powerprofilesctl"} set balanced
      '';
    in
    {
      # intel_pstate only offers performance/powersave governors; the profile sets EPP and the platform profile instead.
      assertions = [
        {
          assertion = config.services.power-profiles-daemon.enable;
          message = "power-profile-ac drives power-profiles-daemon; enable it (laptop aspect).";
        }
      ];

      systemd.services.power-profile-ac = {
        description = "Performance power profile on AC, balanced on battery";
        after = [ "power-profiles-daemon.service" ];
        wants = [ "power-profiles-daemon.service" ];
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = apply;
        };
      };

      services.udev.extraRules = ''
        SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ACTION=="change", RUN+="${config.systemd.package}/bin/systemctl start --no-block power-profile-ac.service"
      '';
    };
}
