_: {
  flake.modules.nixos.wine =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        wineWow64Packages.staging
        wineWow64Packages.fonts
        winetricks
        mono
      ];
    };
}
