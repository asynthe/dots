_: {
  flake.modules.nixos.git = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      git
      git-lfs
      gh
      bfg-repo-cleaner
      jujutsu
    ];
  };
}
