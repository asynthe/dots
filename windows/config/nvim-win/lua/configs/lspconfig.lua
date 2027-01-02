require("nvchad.configs.lspconfig").defaults()

-- Servers installed by Mason (see ensure_installed in plugins/init.lua).
-- None of these need node; add html/cssls/ts_ls/bashls after `winget install OpenJS.NodeJS.LTS`.
vim.lsp.enable { "lua_ls", "basedpyright", "ruff", "marksman", "clangd", "tinymist" }
