_: {
  # Claude Code at Anthropic's latest release (claude-code.json); `claude-update` moves it and rebuilds.
  flake.modules.nixos.claude-code =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      environment.systemPackages = [
        (pkgs.claude-code.override { manifest = lib.importJSON ./claude-code.json; })
      ];
      environment.shellAliases.claude-update = "${config.sys.flake}/scripts/claude-update.sh && nh os switch";
    };
}
