{ inputs, ... }:
{
  flake.modules.nixos.secure-boot =
    { lib, pkgs, ... }:
    {
      imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

      # lanzaboote signs its own UKIs and replaces the systemd-boot installer (notes: nix.md, Secure Boot).
      boot.loader.systemd-boot.enable = lib.mkForce false;
      boot.lanzaboote = {
        enable = true;
        pkiBundle = "/var/lib/sbctl";
        # Short menu titles, "NixOS Linux (7.3) Gen 22" (notes: nix.md). lzbt bakes the title into
        # the signed UKI, so the tool is patched rather than the ESP entries as boot.nix does.
        package = inputs.lanzaboote.packages.${pkgs.stdenv.hostPlatform.system}.lzbt.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ ./lzbt-title.patch ];
        });
      };

      environment.systemPackages = [ pkgs.sbctl ];

      sys.persist.directories = [ "/var/lib/sbctl" ];
    };
}
