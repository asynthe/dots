{ inputs, ... }:
{
  # NixOS-WSL: Windows owns boot, disks and network; NixOS-WSL creates the seat's account.
  flake.modules.nixos.wsl =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      seat = config.sys.people.${config.sys.user};
    in
    {
      imports = [ inputs.nixos-wsl.nixosModules.default ];

      nixpkgs.hostPlatform = "x86_64-linux";

      wsl.enable = true;
      wsl.defaultUser = config.sys.user;
      users.users.${config.sys.user}.shell = lib.mkIf (seat.shell != null) pkgs.${seat.shell};
    };
}
