_: {
  flake.modules.nixos.colord = _: {
    services.colord.enable = true;
    sys.persist.directories = [ "/var/lib/colord" ];
  };
}
