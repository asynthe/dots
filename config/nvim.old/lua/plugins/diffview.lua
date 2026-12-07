return {
    {
        "sindrets/diffview.nvim",
        cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory", "DiffviewToggleFiles" },
        keys = {
            { "<leader>gv", "<cmd>DiffviewOpen<CR>", desc = "Review changes" },
            { "<leader>gV", "<cmd>DiffviewClose<CR>", desc = "Close review" },
            { "<leader>gh", "<cmd>DiffviewFileHistory %<CR>", desc = "File history" },
            { "<leader>gH", "<cmd>DiffviewFileHistory<CR>", desc = "Repo history" },
        },
        opts = {
            enhanced_diff_hl = true,
            view = { merge_tool = { layout = "diff3_mixed" } },
            hooks = {
                view_opened = function()
                    vim.keymap.set("n", "q", "<cmd>DiffviewClose<CR>", { buffer = true, desc = "Close review" })
                end,
            },
        },
    },
}
