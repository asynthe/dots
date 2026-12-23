{
  config,
  lib,
  inputs,
  ...
}:
let
  prefix = "host-";

  hostAspects = lib.filterAttrs (name: _: lib.hasPrefix prefix name) config.flake.modules.nixos;

  # host-<name> becomes nixosConfigurations.<name>, with <name> as hostname (nh picks the output by it).
  mkHost =
    aspect: module:
    let
      name = lib.removePrefix prefix aspect;
    in
    lib.nameValuePair name (
      inputs.nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          module
          {
            networking.hostName = lib.mkDefault name;
            system.nixos.label = name;
          }
        ];
      }
    );
in
{
  flake.nixosConfigurations = lib.mapAttrs' mkHost hostAspects;
}
