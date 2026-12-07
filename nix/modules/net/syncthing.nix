_: {
  flake.modules.nixos.syncthing = _: {
    services.syncthing.enable = true;
    services.syncthing.openDefaultPorts = true;

    sys.persist.directories = [
      {
        directory = "/var/lib/syncthing";
        user = "syncthing";
        group = "syncthing";
        mode = "0700";
      }
    ];
  };
}
