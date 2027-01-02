return {
  {
    "stevearc/conform.nvim",
    opts = require "configs.conform",
  },

  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },

  -- :MasonInstallAll installs these
  {
    "mason-org/mason.nvim",
    opts = {
      ensure_installed = {
        "lua-language-server",
        "stylua",
        "basedpyright",
        "ruff",
        "marksman",
        "clangd",
        "tinymist",
      },
    },
  },

  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = {
        "vim", "vimdoc", "lua", "query",
        "markdown", "markdown_inline", "html", "yaml", "toml", "json",
        "python", "c", "bash", "powershell", "nix", "typst",
      },
    },
  },
}
