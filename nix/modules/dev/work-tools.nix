_: {
  # What work repos need outside their own dev shells (each pins its Node/Python in a flake, via direnv):
  # helper scripts and mise tasks. Language servers: the neovim aspect.
  flake.modules.nixos.work-tools =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        mise
        uv
        python3
        sqlite-interactive
        patchelf
        yq-go
        gnumake
        pkg-config
        chromium # headless PDF rendering
      ];

      # Keep dev shells' build inputs through garbage collection (nix-direnv and `nix develop --profile` roots).
      nix.settings = {
        keep-outputs = true;
        keep-derivations = true;
      };
    };
}
