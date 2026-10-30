{ inputs, ... }:
{
  flake.modules.nixos.steamos =
    { config, lib, ... }:
    {
      # Extra boot entry; the default entry stays Hyprland and doesn't load Jovian at all.
      specialisation.steamos.configuration = {
        imports = [ inputs.jovian.nixosModules.default ];

        system.nixos.tags = [ "steamos" ];

        jovian.steam = {
          enable = true;
          autoStart = true;
          user = config.sys.user;
          desktopSession = "hyprland-uwsm";
        };

        # Jovian logs in through SDDM; the tty1 autologin would start Hyprland next to it.
        services.getty = {
          autologinUser = lib.mkForce null;
          autologinOnce = lib.mkForce false;
        };

        # The Deck UI's Wi-Fi menu and first-run setup talk to NetworkManager; iwd stays the backend.
        networking.networkmanager = {
          enable = lib.mkForce true;
          wifi.backend = "iwd";
        };
      };
    };
}
