_: {
  flake.modules.nixos.work = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      postman
      teams-for-linux
    ];
  };
}
