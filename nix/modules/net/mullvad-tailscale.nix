_: {
  # Tailscale and Mullvad at the same time.
  #  1. Traffic to the tailnet (100.64.0.0/10, fd7a:115c:a1e0::/48) gets Mullvad's split-tunnel
  #     marks, so Mullvad routes it to tailscale0 instead of into its own tunnel.
  #  2. tailscaled itself (control plane, DERP relays, WireGuard to peers) runs excluded from
  #     Mullvad, like `mullvad-exclude`: direct peer connections work, and Tailscale is not cut
  #     off when Mullvad is down. Tailscale and your peers see your real IP for that
  #     (encrypted) traffic, as they do without Mullvad.
  flake.modules.nixos.mullvad-tailscale =
    { config, ... }:
    {
      networking.nftables.tables.mullvad-tailscale = {
        family = "inet";
        content = ''
          # Output hook must be -200..0 and input -100..0, or the tunnel IP leaks silently.
          chain output {
              type route hook output priority 0; policy accept;
              ip  daddr 100.64.0.0/10       ct mark set 0x00000f41 meta mark set 0x6d6f6c65
              ip6 daddr fd7a:115c:a1e0::/48 ct mark set 0x00000f41 meta mark set 0x6d6f6c65
          }

          chain input {
              type filter hook input priority -100; policy accept;
              ip  saddr 100.64.0.0/10       ct mark set 0x00000f41 meta mark set 0x6d6f6c65
              ip6 saddr fd7a:115c:a1e0::/48 ct mark set 0x00000f41 meta mark set 0x6d6f6c65
          }
        '';
      };

      # Exclusion is per PID (`mullvad split-tunnel add`): redo it whenever tailscaled starts
      # (new PID) or the daemon does (fresh list). partOf + wantedBy both: either restarts this.
      systemd.services.tailscaled-mullvad-exclude = {
        description = "Run tailscaled outside the Mullvad tunnel";
        after = [
          "tailscaled.service"
          "mullvad-daemon.service"
        ];
        partOf = [
          "tailscaled.service"
          "mullvad-daemon.service"
        ];
        wantedBy = [
          "tailscaled.service"
          "mullvad-daemon.service"
        ];
        path = [
          config.services.mullvad-vpn.package
          config.systemd.package
        ];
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
          pid=$(systemctl show -p MainPID --value tailscaled.service)
          if [ "''${pid:-0}" -gt 0 ]; then
            mullvad split-tunnel add "$pid"
          fi
        '';
      };
    };
}
