{ config, ... }:
{
  # Coding agents and the Hermes service.
  flake.modules.nixos.profile-ai = {
    imports = with config.flake.modules.nixos; [
      claude-code
      #codex
      hermes
      #ollama
      opencode
      google-backup # uses the Hermes python + Google token
    ];
  };
}
