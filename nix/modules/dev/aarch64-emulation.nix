_: {
  # Run and build aarch64-linux binaries through qemu-user, for the Raspberry Pi 4:
  # its SD images and nixos-rebuild --target-host builds happen here. NixOS also adds
  # aarch64-linux to nix.settings.extra-platforms, so the daemon takes those builds.
  flake.modules.nixos.aarch64-emulation = _: {
    boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
  };
}
