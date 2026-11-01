_: {
  flake.modules.nixos.bluetooth =
    {
      pkgs,
      ...
    }:
    {
      environment.systemPackages = with pkgs; [
        bluetuith
        bluez-tools
      ];

      services.blueman.enable = true;
      hardware.bluetooth.enable = true;
      hardware.bluetooth.powerOnBoot = true;

      sys.persist.directories = [ "/var/lib/bluetooth" ];

      services.pipewire.wireplumber.extraConfig."51-bluetooth-no-autoswitch"."wireplumber.settings" = {
        "bluetooth.autoswitch-to-headset-profile" = false;
      };
    };
}
