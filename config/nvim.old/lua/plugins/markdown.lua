return {
    {
        "MeanderingProgrammer/render-markdown.nvim",
        ft = { "markdown" },
        dependencies = {
            "nvim-treesitter/nvim-treesitter",
            "nvim-tree/nvim-web-devicons",
        },
        opts = {
            heading = {
                icons = { "# ", "## ", "### ", "#### ", "##### ", "###### " },
                backgrounds = { "", "", "", "", "", "" },
            },
            code = {
                disable_background = true,
                language_icon = false,
                language_name = false,
                border = "thin",
                above = "─",
                below = "─",
                language_border = "─",
            },
            bullet = {
                icons = { "-", "-", "-", "-" },
            },
        },
    },

    {
        "iamcco/markdown-preview.nvim",
        cmd = { "MarkdownPreview", "MarkdownPreviewStop", "MarkdownPreviewToggle" },
        ft = { "markdown" },
        build = function()
            vim.fn["mkdp#util#install"]()
        end,
        keys = {
            { "<leader>nv", "<cmd>MarkdownPreviewToggle<CR>", desc = "View in browser" },
        },
    },
}
