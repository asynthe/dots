require("nvchad.configs.lspconfig").defaults()

-- Binaries come from nix (nix/modules/dev/neovim.nix), or a project's direnv shell when it has its own.
local servers = { "html", "cssls", "ts_ls", "pyright", "lua_ls" }
vim.lsp.enable(servers)

-- read :h vim.lsp.config for changing options of lsp servers
