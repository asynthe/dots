{ config, ... }:
{
  # Work repos (~/git/work-*): their tooling and Claude Code.
  flake.modules.nixos.profile-work = {
    imports = with config.flake.modules.nixos; [
      work-tools
      claude-code
    ];
  };
}
