{ config, ... }:
{
  # Network tooling, SOC tools, everyday pentest/RE tools, log forwarding.
  # Heavy kits are devShells (nix/shells): `nix develop ~/git/dots#pentest-extra` / `#re-extra`.
  flake.modules.nixos.profile-security = {
    imports = with config.flake.modules.nixos; [
      net-monitor
      soc-tools
      pentest
      reverse-engineering
      clamav
      # wazuh-syslog: parked. Its collector (192.168.1.142:514) is off the
      # network, so rsyslogd was reading the whole journal ~9% of a core to
      # forward it nowhere. Uncomment when the manager is back.
      # wazuh-syslog
    ];
  };
}
