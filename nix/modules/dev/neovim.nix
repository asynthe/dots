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
