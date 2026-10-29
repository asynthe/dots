_: {
  flake.modules.nixos.ntsync = _: {
    # Wine 11 and Proton sync through /dev/ntsync; without the module they fall back to wineserver round trips.
    boot.kernelModules = [ "ntsync" ];

    services.udev.extraRules = ''
      KERNEL=="ntsync", MODE="0660", TAG+="uaccess"
    '';
  };
}
