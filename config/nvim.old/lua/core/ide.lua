local M = {}

local function notes_root()
    return vim.fs.normalize(require("host").git_root .. "/notes")
end

local function in_notes(dir)
    local root = notes_root()
    dir = vim.fs.normalize(dir)
    return dir == root or vim.startswith(dir, root .. "/")
end

function M.enable()
    vim.g.ide = true
    vim.opt.number = true
    vim.opt.relativenumber = true
    require("lazy").load({ plugins = { "lualine.nvim", "bufferline.nvim" } })
    vim.o.laststatus = 3
    require("nvim-tree.api").tree.open({ path = vim.fn.getcwd() })
end

function M.disable()
    vim.g.ide = false
    vim.opt.number = false
    vim.opt.relativenumber = false
    vim.o.laststatus = 0
    require("nvim-tree.api").tree.close()
end

function M.toggle()
    if vim.g.ide then
        M.disable()
    else
        M.enable()
    end
end

local function side_window(win)
    local buf = vim.api.nvim_win_get_buf(win)
    return vim.bo[buf].filetype == "NvimTree"
        or vim.bo[buf].buftype == "terminal"
        or vim.api.nvim_win_get_config(win).relative ~= ""
end

function M.setup(group)
    local arg = vim.fn.argc() == 1 and vim.fn.argv(0) or nil
    local dir = arg and vim.fn.isdirectory(arg) == 1 and vim.fn.fnamemodify(arg, ":p") or nil
    vim.api.nvim_create_autocmd("VimEnter", {
        group = group,
        nested = true,
        callback = function()
            if not dir or in_notes(dir) then
                return
            end
            vim.cmd.cd(vim.fn.fnameescape(dir))
            local dir_buf = vim.api.nvim_get_current_buf()
            vim.cmd.enew()
            M.enable()
            vim.schedule(function()
                if vim.api.nvim_buf_is_valid(dir_buf) and vim.fn.bufwinid(dir_buf) == -1 then
                    pcall(vim.api.nvim_buf_delete, dir_buf, { force = true })
                end
            end)
        end,
    })

    vim.api.nvim_create_autocmd("QuitPre", {
        group = group,
        callback = function()
            local current = vim.api.nvim_get_current_win()
            if side_window(current) then
                return
            end
            local others = {}
            for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
                if win ~= current then
                    if not side_window(win) then
                        return
                    end
                    table.insert(others, win)
                end
            end
            for _, win in ipairs(others) do
                pcall(vim.api.nvim_win_close, win, true)
            end
        end,
    })
end

return M
