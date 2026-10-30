return {
    {
        "projekt0n/github-nvim-theme",
        lazy = false,
        priority = 1000,
        opts = {
            options = {
                transparent = true,
            },
        },
        config = function(_, opts)
            require("github-theme").setup(opts)
            vim.cmd.colorscheme("github_dark")
            vim.api.nvim_set_hl(0, "TabLineFill", {})
            vim.api.nvim_set_hl(0, "RenderMarkdownCode", {})
            vim.api.nvim_set_hl(0, "RenderMarkdownCodeBorder", { bg = "#30363d" })
            vim.api.nvim_set_hl(0, "RenderMarkdownCodeInline", { fg = "#a5d6ff" })
        end,
    },
}
