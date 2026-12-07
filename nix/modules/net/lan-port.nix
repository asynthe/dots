_: {
  # A TCP port open to the local network only while you need it (a dev server for your phone,
  # audioland on :3000), instead of a permanent hole in the firewall.
  #
  #   lan-port run 3000 -- cargo run   open while the command runs, closed when it exits
  #   lan-port open 3000               / lan-port close 3000
  #   lan-port list
  #
  # Each port is a lan-port@<port> unit: starting it asks for your password (polkit), so a
  # program running as you can't open ports silently. A firewall reload closes them all.
  flake.modules.nixos.lan-port =
    { pkgs, ... }:
    let
      nft = "${pkgs.nftables}/bin/nft";
      chain = "inet nixos-fw input-allow";
      checkPort = ''
        case "$1" in "" | *[!0-9]*) echo "lan-port: not a port: $1" >&2; exit 2 ;; esac
        [ "$1" -ge 1 ] && [ "$1" -le 65535 ] || { echo "lan-port: out of range: $1" >&2; exit 2; }
      '';
      openPort = pkgs.writeShellScript "lan-port-open" ''
        ${checkPort}
        ${nft} insert rule ${chain} ip saddr '{ 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 }' \
          tcp dport "$1" accept comment "\"lan-port-$1\""
        ${nft} insert rule ${chain} ip6 saddr '{ fe80::/10, fc00::/7 }' \
          tcp dport "$1" accept comment "\"lan-port-$1\""
      '';
      closePort = pkgs.writeShellScript "lan-port-close" ''
        ${checkPort}
        ${nft} -a list chain ${chain} |
          ${pkgs.gnused}/bin/sed -n "s/.*comment \"lan-port-$1\" # handle \([0-9]*\)$/\1/p" |
          while read -r h; do ${nft} delete rule ${chain} handle "$h"; done
      '';
      lan-port = pkgs.writeShellApplication {
        name = "lan-port";
        runtimeInputs = [ pkgs.systemd ];
        text = ''
          usage() {
            cat >&2 <<'EOF'
          lan-port: open a TCP port to the local network only while needed.
            lan-port run PORT -- CMD [ARGS...]   open, run CMD, close when it exits
            lan-port open PORT
            lan-port close PORT
            lan-port list
          EOF
            exit 2
          }
          cmd="''${1:-}"
          case "$cmd" in
            open) systemctl start "lan-port@''${2:?port}.service" ;;
            close) systemctl stop "lan-port@''${2:?port}.service" ;;
            list) systemctl list-units --plain --no-legend 'lan-port@*.service' | cut -d' ' -f1 ;;
            run)
              port="''${2:?port}"
              [ "''${3:-}" = "--" ] || usage
              shift 3
              [ $# -gt 0 ] || usage
              systemctl start "lan-port@$port.service"
              trap 'systemctl stop "lan-port@$port.service"' EXIT
              trap 'exit 130' INT TERM HUP
              "$@"
              ;;
            *) usage ;;
          esac
        '';
      };
    in
    {
      systemd.services."lan-port@" = {
        description = "TCP port %i open to the local network";
        after = [ "nftables.service" ];
        partOf = [ "nftables.service" ]; # the rules go with a firewall reload; so does the unit
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${openPort} %i";
          ExecStop = "${closePort} %i";
        };
      };
      environment.systemPackages = [ lan-port ];
    };
}
