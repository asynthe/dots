_: {
  flake.modules.nixos.net-monitor = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      bandwhich
      bmon
      nethogs
      speedtest-cli
    ];
  };
}
