{ inputs, ... }:
{
  # Fallback for packages that fail to build on unstable: name them in
  # sys.stable.packages and they come from nixpkgs-stable instead, so the
  # rebuild goes through. Drop the name once unstable builds it again.
  # One-off uses can reach the stable set directly as pkgs.stable.<name>.
  flake.modules.nixos.core =
    { config, lib, ... }:
    {
      options.sys.stable.packages = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        example = [ "wineWow64Packages" ];
        description = "Top-level nixpkgs attributes taken from nixpkgs-stable instead of unstable";
      };

      config = {
        nixpkgs.overlays = [
          (
            _final: prev:
            let
              stable = import inputs.nixpkgs-stable {
                inherit (prev.stdenv.hostPlatform) system;
                inherit (config.nixpkgs) config;
              };
            in
            {
              inherit stable;
            }
            // lib.genAttrs config.sys.stable.packages (name: stable.${name})
          )
        ];

        # Rebuilds print what is still held back, so the list doesn't go stale silently.
        warnings = lib.optional (config.sys.stable.packages != [ ]) (
          "sys.stable.packages: from nixpkgs-stable: "
          + lib.concatStringsSep ", " config.sys.stable.packages
          + ". Retry unstable now and then."
        );
      };
    };
}
