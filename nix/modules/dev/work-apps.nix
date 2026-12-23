_: {
  flake.modules.nixos.work-apps = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      postman
      teams-for-linux
    ];
  };
}
