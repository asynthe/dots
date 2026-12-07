return {
    {
        "m4xshen/hardtime.nvim",
        event = "VeryLazy",
        cmd = "Hardtime",
        keys = {
            { "<leader>uh", "<cmd>Hardtime toggle<CR>", desc = "Motion coach" },
            { "<leader>uH", "<cmd>Hardtime report<CR>", desc = "Motion habits report" },
        },
        opts = {
            restriction_mode = "hint",
            disable_mouse = false,
            disabled_filetypes = {
                "NvimTree",
                "oil",
                "alpha",
                "lazy",
                "DiffviewFiles",
                "snacks_terminal",
                "fzf",
            },
        },
    },
    {
        "ThePrimeagen/vim-be-good",
        cmd = "VimBeGood",
    },
}
