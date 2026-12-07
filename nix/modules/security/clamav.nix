# ClamAV without a resident daemon: freshclam keeps the signatures current and a daily
# `clamscan` (loads ~1 GB of signatures, scans, exits) replaces clamd + on-access scanning,
# which held ~1 GB of RAM all the time. New downloads are no longer checked as they are
# opened; scan one by hand with `clamscan <file>`.
# Detections land in the journal: `journalctl -u clamav-scan | grep FOUND`.
_: {
  flake.modules.nixos.clamav =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      home = config.users.users.${config.sys.user}.home;
      cfg = config.sys.clamav;
      # Huge, low-risk or scanned elsewhere: /home/shared is bind mounts of the archive.
      exclude = [
        "^/home/shared/"
        "^${home}/\\.local/share/Steam/"
        "^${home}/\\.cache/"
        "^${home}/vm/"
        "^/var/lib/libvirt/images/"
        "^/var/lib/clamav/"
      ]
      ++ cfg.exclude;
      # Each regex goes to both --exclude (files) and --exclude-dir (directories).
      excludeArgs = lib.concatMapStringsSep " " (
        r: "--exclude=${lib.escapeShellArg r} --exclude-dir=${lib.escapeShellArg r}"
      ) exclude;
    in
    {
      options.sys.clamav = {
        scanDirectories = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [
            "/home"
            "/var/lib"
            "/tmp"
            "/etc"
            "/var/tmp"
          ];
          description = "Trees the daily scan walks";
        };

        exclude = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Extra exclude regexes for the daily scan; hosts add their big trees";
        };
      };

      config = {
        services.clamav = {
          daemon.enable = false;
          updater.enable = true;
        };
        environment.systemPackages = [ pkgs.clamav ]; # clamscan for one-off checks

        systemd.services.clamav-scan = {
          description = "ClamAV daily scan";
          after = [ "clamav-freshclam.service" ];
          serviceConfig = {
            Type = "oneshot";
            Slice = "system-clamav.slice";
            Nice = 19;
            IOSchedulingClass = "idle";
            # 1 = something was found: a result, not a failure (it is in the journal).
            SuccessExitStatus = [ 1 ];
          };
          script = ''
            exec ${pkgs.clamav}/bin/clamscan --recursive --infected --cross-fs=yes \
              --database=/var/lib/clamav ${excludeArgs} \
              ${lib.escapeShellArgs cfg.scanDirectories}
          '';
        };

        # Persistent: a laptop asleep at scan time scans when it next wakes.
        systemd.timers.clamav-scan = {
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnCalendar = "daily";
            Persistent = true;
            RandomizedDelaySec = "30min";
          };
        };

        # Scans yield to games and builds.
        systemd.slices.system-clamav.sliceConfig = {
          CPUWeight = 20;
          IOWeight = 20;
        };

        # Signatures (~300 MB); refetching them every boot gets the mirror to rate-limit us.
        sys.persist.directories = [
          {
            directory = "/var/lib/clamav";
            user = "clamav";
            group = "clamav";
            mode = "0755";
          }
        ];
      };
    };
}
