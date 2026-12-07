# perSystem `pkgs` with unfree allowed, so devShells (burpsuite, ...) match the hosts' nixpkgs.config.
{ inputs, ... }:
{
  perSystem =
    { system, ... }:
    {
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    };
}
