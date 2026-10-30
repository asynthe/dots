local function close(buf)
    require("snacks").bufdelete(buf)
end

local function goto_buffer(n)
    return function()
        require("bufferline").go_to(n, true)
    end
end

local keys = {
    { "<S-h>", "<cmd>BufferLineCyclePrev<CR>", desc = "Previous buffer" },
    { "<S-l>", "<cmd>BufferLineCycleNext<CR>", desc = "Next buffer" },
    { "[b", "<cmd>BufferLineCyclePrev<CR>", desc = "Previous buffer" },
    { "]b", "<cmd>BufferLineCycleNext<CR>", desc = "Next buffer" },
    { "[B", "<cmd>BufferLineMovePrev<CR>", desc = "Move buffer left" },
    { "]B", "<cmd>BufferLineMoveNext<CR>", desc = "Move buffer right" },
    { "<leader>bd", close, desc = "Close buffer" },
    { "<leader>bo", "<cmd>BufferLineCloseOthers<CR>", desc = "Close other buffers" },
    { "<leader>bl", "<cmd>BufferLineCloseLeft<CR>", desc = "Close buffers to the left" },
    { "<leader>br", "<cmd>BufferLineCloseRight<CR>", desc = "Close buffers to the right" },
    { "<leader>bp", "<cmd>BufferLineTogglePin<CR>", desc = "Pin buffer" },
    { "<leader>bb", "<cmd>BufferLinePick<CR>", desc = "Pick buffer" },
    { "<leader>bc", "<cmd>BufferLinePickClose<CR>", desc = "Pick buffer to close" },
}
for i = 1, 9 do
    table.insert(keys, { "<leader>" .. i, goto_buffer(i), desc = "Buffer " .. i })
end

return {
    {
        "akinsho/bufferline.nvim",
        version = "*",
        event = "VeryLazy",
        dependencies = { "nvim-tree/nvim-web-devicons", "folke/snacks.nvim" },
        keys = keys,
        opts = {
            highlights = function(defaults)
                local hl = {}
                for name, spec in pairs(defaults.highlights) do
                    hl[name] = vim.tbl_extend("force", spec, { bg = "NONE" })
                end
                return hl
            end,
            options = {
                mode = "buffers",
                close_command = close,
                right_mouse_command = close,
                middle_mouse_command = close,
                diagnostics = "nvim_lsp",
                always_show_bufferline = false,
                show_buffer_close_icons = true,
                show_close_icon = false,
                separator_style = "thin",
                hover = { enabled = true, delay = 150, reveal = { "close" } },
                offsets = {
                    { filetype = "NvimTree", text = "Files", highlight = "Directory", separator = true },
                    { filetype = "DiffviewFiles", text = "Changes", highlight = "Directory", separator = true },
                },
            },
        },
    },
}
