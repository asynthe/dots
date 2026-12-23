_: {
  flake.modules.nixos.ssh = { config, lib, ... }: {
    config =
      let
        hasKeys = lib.any (
          name: config.users.users.${name}.openssh.authorizedKeys.keys != [ ]
        ) config.sys.admins;
      in
      {
        services.openssh = {
          enable = true;
          # Not on every interface: only the local network (rules below) and Tailscale
          # (a trusted interface, nix/modules/net/tailscale.nix).
          openFirewall = false;
          settings = {
            PasswordAuthentication = !hasKeys;
            KbdInteractiveAuthentication = !hasKeys;
            PermitRootLogin = "no";
          };
        };
        networking.firewall.extraInputRules = ''
          ip saddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 } tcp dport 22 accept comment "ssh from the LAN"
          ip6 saddr { fe80::/10, fc00::/7 } tcp dport 22 accept comment "ssh from the LAN"
        '';
      };
  };
}
