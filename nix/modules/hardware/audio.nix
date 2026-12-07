_: {
  flake.modules.nixos.audio = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      alsa-utils
      pulsemixer
      wiremix
    ];

    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      audio.enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      # jack: pw-jack from pkgs.pipewire.jack instead; jack.enable sets a
      # global LD_LIBRARY_PATH, deprecated upstream for exactly that.
      wireplumber.enable = true;
    };
  };
}
