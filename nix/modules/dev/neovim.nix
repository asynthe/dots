_: {
  flake.modules.nixos.neovim = { pkgs, ... }: {
    # Lets Mason's prebuilt (dynamically linked) LSP/formatter binaries run.
    programs.nix-ld.enable = true;

    environment.systemPackages = with pkgs; [
      neovim

      # Temporarily disabled while rebuilding the config from scratch (neovim course).
      # git
      gcc # nvim-treesitter compiles parsers
      # nodejs
      # tree-sitter

      # ripgrep
      # fd

      # yazi

      # nixd
      # bash-language-server
      # pyright
      # rust-analyzer
      # typescript-language-server
      # marksman
      # lua-language-server
      # gopls
      # vscode-langservers-extracted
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
