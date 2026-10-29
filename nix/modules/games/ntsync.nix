_: {
  flake.modules.nixos.ntsync =
    { pkgs, ... }:
    {
      # Wine 11 and Proton sync through /dev/ntsync; without the module they fall back to wineserver round trips.
      boot.kernelModules = [ "ntsync" ];

      # uaccess only takes effect before 73-seat-late.rules; extraRules lands in 99-local.rules.
      services.udev.packages = [
        (pkgs.writeTextDir "lib/udev/rules.d/70-ntsync.rules" ''
          KERNEL=="ntsync", MODE="0660", TAG+="uaccess"
        '')
      ];
    };
}
