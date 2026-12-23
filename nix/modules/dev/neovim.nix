_: {
  flake.modules.nixos.neovim = { pkgs, ... }: {
    # Mason's prebuilt binaries run through nix-ld (profile-core).
    programs.neovim = {
      enable = true;
      defaultEditor = true;
      viAlias = true;
      vimAlias = true;
    };

    environment.systemPackages = with pkgs; [
      gcc # nvim-treesitter compiles parsers

      # Language servers in config/nvim (also Claude Code's LSP tool). In a direnv folder the project's own
      # come first on PATH, and typescript-language-server uses the project's node_modules/typescript.
      pyright
      typescript-language-server
      typescript
      vscode-langservers-extracted # html, cssls
      lua-language-server

      # Temporarily disabled while rebuilding the config from scratch (neovim course).
      # git
      # nodejs
      # tree-sitter

      # ripgrep
      # fd

      # yazi

      # nixd
      # bash-language-server
      # rust-analyzer
      # marksman
      # gopls
      # yaml-language-server

      # stylua
      # nixfmt
      # ruff
      # shfmt
      # prettierd

      # wl-clipboard

      # imagemagick
    ];
  };
}
