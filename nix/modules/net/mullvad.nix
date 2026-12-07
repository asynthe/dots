_: {
  flake.modules.nixos.mullvad =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.sys.mullvad;
      onOff = b: if b then "on" else "off";

      # Same name as the real program and higher priority, so menu entries, Hyprland
      # autostart and the shell all start it outside the tunnel.
      excluded =
        pkg:
        let
          exe = lib.getExe pkg;
        in
        lib.hiPrio (
          pkgs.writeShellScriptBin (baseNameOf exe) ''
            exec /run/wrappers/bin/mullvad-exclude ${exe} "$@"
          ''
        );
    in
    {
      options.sys.mullvad = {
        autoConnect = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Connect when the daemon starts";
        };

        # Off: a boot where the tunnel can't come up (captive portal, Mullvad outage) still gets online.
        lockdown = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = ''
            Block all traffic while the tunnel is down, from early boot on.
            Also blocks captive portals and Tailscale's control plane while disconnected.
          '';
        };

        exclude = lib.mkOption {
          type = lib.types.listOf lib.types.package;
          default = [ ];
          example = lib.literalExpression "[ pkgs.vesktop ]";
          description = ''
            Programs that always run outside the tunnel (split tunneling). Linux has no
            app list in the daemon; each is wrapped to start through mullvad-exclude.
            An instance already running when this changes has to be restarted.
          '';
        };
      };

      config = {
        services.mullvad-vpn.enable = true;
        services.mullvad-vpn.gui.enable = true;

        assertions = [
          {
            assertion = cfg.exclude != [ ] -> config.services.mullvad-vpn.enableExcludeWrapper;
            message = "sys.mullvad.exclude needs services.mullvad-vpn.enableExcludeWrapper";
          }
        ];
        environment.systemPackages = map excluded cfg.exclude;

        # Lockdown only starts when the daemon does; this closes the gap from network-up to then.
        # Safe beside the NixOS firewall: it doesn't flush the ruleset (flushRuleset = false).
        services.mullvad-vpn.enableEarlyBootBlocking = cfg.lockdown;

        # The daemon keeps these in settings.json with no NixOS option; apply them on every
        # daemon start so a GUI reset or a fresh install can't silently undo them.
        systemd.services.mullvad-settings = {
          description = "Apply declared Mullvad settings";
          after = [ "mullvad-daemon.service" ];
          requires = [ "mullvad-daemon.service" ];
          partOf = [ "mullvad-daemon.service" ];
          wantedBy = [ "mullvad-daemon.service" ];
          path = [ config.services.mullvad-vpn.package ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
          # The daemon is Type=simple: wait for its socket to answer.
          script = ''
            for _ in $(seq 30); do
              mullvad status >/dev/null 2>&1 && break
              sleep 1
            done
            mullvad lockdown-mode set ${onOff cfg.lockdown}
            mullvad auto-connect set ${onOff cfg.autoConnect}
          '';
        };

        sys.persist.directories = [ "/etc/mullvad-vpn" ];
      };
    };
}
