{ config, ... }:
{
  # Bare-metal hosts: users, secrets (sops, gpg, pass), boot, network, ssh.
  flake.modules.nixos.profile-metal = {
    imports = with config.flake.modules.nixos; [
      auth
      sops
      gpg
      pass
      boot
      boot-silent
      network
      ssh
    ];
  };
}
