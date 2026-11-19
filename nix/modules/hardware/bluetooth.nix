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

      # USB autosuspend makes the Intel BE200's BT half (8087:0036) flaky.
      boot.extraModprobeConfig = "options btusb enable_autosuspend=0";

      sys.persist.directories = [ "/var/lib/bluetooth" ];

      services.pipewire.wireplumber.extraConfig."51-bluetooth-no-autoswitch"."wireplumber.settings" = {
        "bluetooth.autoswitch-to-headset-profile" = false;
      };
    };
}
