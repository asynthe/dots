local panels = {}

local function leave(dir)
    return function()
        vim.cmd.stopinsert()
        vim.cmd.wincmd(dir)
    end
end

local function opts(n, create)
    return {
        count = n,
        create = create,
        win = {
            position = "right",
            width = 0.4,
            enter = false,
            wo = { winbar = "" },
            keys = {
                nav_left = { "<C-h>", leave("h"), mode = "t", desc = "Window left" },
            },
        },
    }
end

local function resume_cmd()
    local out = vim.system({ "opencode", "session", "list" }, { text = true }):wait(2000)
    if out.code == 0 and (out.stdout or ""):match("^ses_") then
        return { "opencode", "--continue" }
    end
    return { "opencode" }
end

local function terminal(n, create)
    local cmd = panels[n] or resume_cmd()
    panels[n] = cmd
    return require("snacks.terminal").get(cmd, opts(n, create))
end

local function toggle()
    local n = vim.v.count1
    panels[n] = panels[n] or resume_cmd()
    require("snacks.terminal").toggle(panels[n], opts(n))
end

local function new_panel(args)
    return function()
        local n = 1
        while panels[n] and terminal(n, false) do
            n = n + 1
        end
        panels[n] = vim.list_extend({ "opencode" }, args or {})
        local win = terminal(n, true)
        if win then
            win:show()
            win:focus()
        end
    end
end

local function pick()
    local items = {}
    for n in pairs(panels) do
        local win = terminal(n, false)
        if win then
            local title = vim.b[win.buf].term_title or table.concat(panels[n], " ")
            local label = title:match("^%d+:") and title or n .. ": " .. title
            table.insert(items, { n = n, win = win, label = label })
        end
    end
    table.sort(items, function(a, b)
        return a.n < b.n
    end)
    if #items == 0 then
        vim.notify("No opencode panels open")
        return
    end
    vim.ui.select(items, {
        prompt = "opencode panels",
        format_item = function(item)
            return item.label
        end,
    }, function(item)
        if item then
            item.win:show()
            item.win:focus()
        end
    end)
end

return {
    {
        "nickjvandyke/opencode.nvim",
        dependencies = { "folke/snacks.nvim" },
        keys = {
            {
                "<leader>aa",
                function()
                    require("opencode").ask("@this: ")
                end,
                mode = { "n", "x" },
                desc = "Ask opencode",
            },
            {
                "<leader>ab",
                function()
                    require("opencode").ask("@buffer: ")
                end,
                desc = "Ask about buffer",
            },
            {
                "<leader>as",
                function()
                    require("opencode").select()
                end,
                mode = { "n", "x" },
                desc = "Select opencode action",
            },
            { "<leader>ao", toggle, desc = "Toggle opencode (count picks panel)" },
            { "<leader>an", new_panel(), desc = "New clean opencode panel" },
            { "<leader>al", pick, desc = "List opencode panels" },
            { "<C-.>", toggle, mode = { "n", "t" }, desc = "Toggle opencode" },
            {
                "go",
                function()
                    return require("opencode").operator("@this")
                end,
                mode = { "n", "x" },
                expr = true,
                desc = "Send range to opencode",
            },
            {
                "goo",
                function()
                    return require("opencode").operator("@this") .. "_"
                end,
                expr = true,
                desc = "Send line to opencode",
            },
        },
        init = function()
            vim.g.opencode_opts = {
                server = {
                    start = function()
                        terminal(1, true):show()
                    end,
                },
            }
        end,
    },
}
