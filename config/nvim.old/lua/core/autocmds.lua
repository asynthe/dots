local augroup = vim.api.nvim_create_augroup("UserAutocmds", { clear = true })

vim.api.nvim_create_autocmd("LspAttach", {
    group = augroup,
    callback = function(ev)
        local client = vim.lsp.get_client_by_id(ev.data.client_id)
        if client and client:supports_method("textDocument/completion") then
            vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
        end
    end,
})

vim.api.nvim_create_autocmd("FileType", {
    group = augroup,
    pattern = "markdown",
    callback = function(ev)
        vim.opt_local.foldmethod = "expr"
        vim.opt_local.foldexpr = "v:lua.vim.treesitter.foldexpr()"
        vim.opt_local.foldlevel = 99
        vim.opt_local.foldenable = true
        vim.opt_local.conceallevel = 2
        vim.opt_local.concealcursor = "n"
        vim.opt_local.expandtab = true
        vim.opt_local.tabstop = 2
        vim.opt_local.shiftwidth = 2

        vim.keymap.set("i", "<C-CR>", function()
            local marker = vim.api.nvim_get_current_line():match("^(%s*[-*+] )")
            return marker and ("<CR>" .. marker) or "<CR>"
        end, { buffer = ev.buf, expr = true, desc = "New list item" })
        vim.keymap.set("n", "<leader>nf", "zMzvzz", { buffer = ev.buf, desc = "Focus section" })
    end,
})

vim.api.nvim_create_autocmd("FileType", {
    group = augroup,
    pattern = "typst",
    callback = function(ev)
        vim.opt_local.expandtab = true
        vim.opt_local.tabstop = 2
        vim.opt_local.shiftwidth = 2

        local typst = require("core.typst")
        vim.keymap.set("n", "<leader>p", typst.preview, { buffer = ev.buf, desc = "Preview book" })
        vim.keymap.set("n", "<leader>P", typst.stop, { buffer = ev.buf, desc = "Stop preview" })
    end,
})

vim.api.nvim_create_autocmd("BufWritePre", {
    group = augroup,
    pattern = "*.md",
    callback = function(ev)
        local buf = ev.buf
        local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
        local last = #lines
        while last > 1 and lines[last]:match("^%s*$") do
            last = last - 1
        end
        if last == #lines - 1 then
            return
        end
        local win = vim.fn.bufwinid(buf)
        local cursor = win ~= -1 and vim.api.nvim_win_get_cursor(win) or nil
        vim.api.nvim_buf_set_lines(buf, last, -1, false, { "" })
        if cursor then
            local count = vim.api.nvim_buf_line_count(buf)
            vim.api.nvim_win_set_cursor(win, { math.min(cursor[1], count), cursor[2] })
        end
    end,
})

require("core.codeblocks").setup(augroup)
require("core.ide").setup(augroup)

vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "TermLeave", "TermClose" }, {
    group = augroup,
    callback = function()
        if vim.fn.getcmdwintype() == "" and vim.bo.buftype == "" then
            vim.cmd.checktime()
        end
    end,
})

vim.api.nvim_create_autocmd("FileChangedShellPost", {
    group = augroup,
    callback = function(ev)
        vim.notify("Reloaded " .. vim.fn.fnamemodify(ev.file, ":~:."), vim.log.levels.INFO)
    end,
})

vim.api.nvim_create_autocmd("TextYankPost", {
    group = augroup,
    callback = function()
        (vim.hl or vim.highlight).on_yank({ timeout = 150 })
    end,
})

vim.api.nvim_create_autocmd("BufReadPost", {
    group = augroup,
    callback = function(ev)
        local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
        if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
            pcall(vim.api.nvim_win_set_cursor, 0, mark)
        end
    end,
})
