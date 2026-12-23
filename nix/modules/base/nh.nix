_: {
  flake.modules.nixos.nh = { config, ... }: {
    programs.nh = {
      enable = true;
      clean.enable = true;
      clean.extraArgs = "--keep 3";
      # Mornings; the timer is Persistent, so a laptop asleep at 08:00 cleans on wake.
      clean.dates = "*-*-* 08:00:00";
      flake = config.sys.flake;
    };
    environment.shellAliases.rebuild = "nh os switch";
  };
}
