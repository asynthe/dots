_: {
  flake.modules.nixos.network =
    {
      pkgs,
      ...
    }:
    {
      environment.systemPackages = with pkgs; [
        macchanger
        impala
      ];
      networking.nftables.enable = true;

      # iwd does DHCP itself (EnableNetworkConfiguration below). NixOS's default dhcpcd ran on
      # top of it, added a stray 169.254 address and held boot ~13 s waiting for its own lease.
      networking.useDHCP = false;

      networking.networkmanager.enable = false;
      networking.wireless.iwd = {
        enable = true;
        settings.Settings.AutoConnect = true;
        settings.General.EnableNetworkConfiguration = true;
        # A random MAC per network, the same each time on that network: campus and café
        # networks can't follow the laptop around, and captive portals still remember it.
        settings.General.AddressRandomization = "network";
        settings.Network.NameResolvingService = "systemd";
      };
      sys.persist.directories = [ "/var/lib/iwd" ];

      services.resolved = {
        enable = true;
        settings.Resolve.FallbackDNS = [
          "1.1.1.1"
          "1.0.0.1"
        ];
        # Name lookups broadcast to the LAN: LLMNR is what Responder-style attacks poison,
        # and mDNS announces the laptop. Nothing here needs either.
        settings.Resolve.LLMNR = "no";
        settings.Resolve.MulticastDNS = "no";
      };
      networking.interfaces.tailscale0.useDHCP = false;
    };
}
