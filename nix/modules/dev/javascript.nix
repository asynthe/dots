_: {
  flake.modules.nixos.javascript = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      # nixpkgs' default (24): ~/git/rea pins 24.x, work's ngx-esp takes ^22.14 || >=24, and
      # neovim.nix installs the same package, so there's one `node` (no buildEnv collision).
      nodejs
      yarn
      typescript
      typescript-language-server
      prettierd
      eslint_d
    ];
  };
}
