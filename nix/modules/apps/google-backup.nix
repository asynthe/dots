_: {
  # Google Calendar + Maps points backup (scripts/backup/google_backup.py).
  # Replaces the hand-made ~/.config/systemd/user/google-backup.{service,timer}.
  flake.modules.nixos.google-backup =
    { config, lib, ... }:
    let
      cfg = config.sys.googleBackup;
      home = "/home/${config.sys.user}";
    in
    {
      options.sys.googleBackup = {
        outDir = lib.mkOption {
          type = lib.types.str;
          default = "${home}/ben/backup/google";
          description = "Folder that receives backup_<stamp>.tar.gz";
        };
        takeoutDir = lib.mkOption {
          type = lib.types.str;
          default = "${home}/Downloads";
          description = "Local folder searched for takeout-*.zip (Drive is always searched too)";
        };
        onCalendar = lib.mkOption {
          type = lib.types.str;
          default = "*-*-1/3 23:00";
          description = "systemd OnCalendar expression; default every 3 days (1,4,7…31 of each month), \"Sun 23:00\" for weekly";
        };
      };

      config = {
        systemd.user.services.google-backup = {
          description = "Back up Google Calendar + Maps points to ${cfg.outDir}";
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          unitConfig.ConditionUser = config.sys.user;
          # Google token in the personal Hermes profile; the script borrows Hermes' python.
          environment.HERMES_HOME = "${home}/.local/share/hermes";
          path = [ "/run/current-system/sw" ];
          serviceConfig = {
            Type = "oneshot";
            # Run from the checkout, so script edits apply without a rebuild.
            ExecStart = lib.escapeShellArgs [
              "${config.sys.flake}/scripts/backup/google_backup.py"
              "--out-dir"
              cfg.outDir
              "--takeout-dir"
              cfg.takeoutDir
            ];
            SyslogIdentifier = "google-backup";
          };
        };

        systemd.user.timers.google-backup = {
          description = "Google Calendar + Maps backup (${cfg.onCalendar})";
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnCalendar = cfg.onCalendar;
            # Catch up at next login if the laptop was off at the scheduled time.
            Persistent = true;
            RandomizedDelaySec = "10min";
          };
        };
      };
    };
}
