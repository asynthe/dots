local M = {}

local ns = vim.api.nvim_create_namespace("codeblock_lang")

local default = { fg = "#30363d" }

local palette = {
    powershell = { fg = "#2f81f7", bg = "#0d1f33" },
    go = { fg = "#39c5cf" },
    rust = { fg = "#f0883e" },
    python = { fg = "#e3b341" },
    typescript = { fg = "#4493f8" },
    javascript = { fg = "#f1e05a" },
    lua = { fg = "#8b9cff" },
    nix = { fg = "#7ebae4" },
    bash = { fg = "#3fb950" },
    csharp = { fg = "#a371f7" },
    c = { fg = "#8b949e" },
    cpp = { fg = "#f778ba" },
    html = { fg = "#e34c26" },
    css = { fg = "#db61a2" },
    sql = { fg = "#d29922" },
    json = { fg = "#8b949e" },
    yaml = { fg = "#8b949e" },
    toml = { fg = "#8b949e" },
    typst = { fg = "#239dad" },
}

local alias = {
    ps1 = "powershell",
    pwsh = "powershell",
    golang = "go",
    rs = "rust",
    py = "python",
    ts = "typescript",
    tsx = "typescript",
    js = "javascript",
    jsx = "javascript",
    sh = "bash",
    zsh = "bash",
    shell = "bash",
    console = "bash",
    cs = "csharp",
    ["c#"] = "csharp",
    ["c++"] = "cpp",
    yml = "yaml",
    jsonc = "json",
    htm = "html",
}

local blocks = {}

local function resolve(lang)
    lang = lang:lower()
    return alias[lang] or lang
end

local function hl_name(lang, kind)
    return "CodeBlock" .. kind .. "_" .. lang:gsub("[^%w]", "_")
end

local function define(lang, spec)
    vim.api.nvim_set_hl(0, hl_name(lang, "Line"), { fg = spec.fg })
    vim.api.nvim_set_hl(0, hl_name(lang, "Label"), { fg = spec.fg, bold = true })
    if spec.bg then
        vim.api.nvim_set_hl(0, hl_name(lang, "Bg"), { bg = spec.bg })
    end
end

local function highlights()
    define("default", default)
    for lang, spec in pairs(palette) do
        define(lang, spec)
    end
end

local function scan(buf)
    local found, open = {}, nil
    for i, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
        local fence, info = line:match("^%s*(```+)%s*(.-)%s*$")
        if not fence then
            fence, info = line:match("^%s*(~~~+)%s*(.-)%s*$")
        end
        if fence then
            if not open then
                open = { start = i - 1, fence = fence, lang = info:match("^([^%s{]+)") }
            elseif info == "" and fence:sub(1, 1) == open.fence:sub(1, 1) and #fence >= #open.fence then
                open.stop = i - 1
                table.insert(found, open)
                open = nil
            end
        end
    end
    blocks[buf] = found
end

local function draw(buf)
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    if vim.fn.mode():match("^[iR]") then
        return
    end
    local cursor = vim.api.nvim_get_current_buf() == buf and vim.api.nvim_win_get_cursor(0)[1] - 1 or -1
    local width = math.max(vim.o.columns, 200)
    for _, block in ipairs(blocks[buf] or {}) do
        local lang = block.lang and resolve(block.lang)
        local spec = lang and palette[lang]
        local key = spec and lang or "default"
        local line_hl, label_hl = hl_name(key, "Line"), hl_name(key, "Label")
        if block.start ~= cursor then
            local chunks = { { string.rep("─", width), line_hl } }
            if block.lang then
                chunks = {
                    { "── ", line_hl },
                    { block.lang, label_hl },
                    { " " .. string.rep("─", width), line_hl },
                }
            end
            vim.api.nvim_buf_set_extmark(buf, ns, block.start, 0, {
                virt_text = chunks,
                virt_text_pos = "overlay",
                priority = 10000,
            })
        end
        if block.stop ~= cursor then
            vim.api.nvim_buf_set_extmark(buf, ns, block.stop, 0, {
                virt_text = { { string.rep("─", width), line_hl } },
                virt_text_pos = "overlay",
                priority = 10000,
            })
        end
        if spec and spec.bg and block.stop > block.start + 1 then
            vim.api.nvim_buf_set_extmark(buf, ns, block.start + 1, 0, {
                end_row = block.stop,
                hl_group = hl_name(lang, "Bg"),
                hl_eol = true,
                priority = 200,
            })
        end
    end
end

function M.setup(group)
    highlights()
    local pattern = { "*.md", "*.markdown", "*.mdx" }
    vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = highlights })
    vim.api.nvim_create_autocmd({ "BufEnter", "TextChanged", "InsertLeave" }, {
        group = group,
        pattern = pattern,
        callback = function(ev)
            scan(ev.buf)
            draw(ev.buf)
        end,
    })
    vim.api.nvim_create_autocmd("CursorMoved", {
        group = group,
        pattern = pattern,
        callback = function(ev)
            draw(ev.buf)
        end,
    })
    vim.api.nvim_create_autocmd("InsertEnter", {
        group = group,
        pattern = pattern,
        callback = function(ev)
            vim.api.nvim_buf_clear_namespace(ev.buf, ns, 0, -1)
        end,
    })
    vim.api.nvim_create_autocmd("BufWipeout", {
        group = group,
        callback = function(ev)
            blocks[ev.buf] = nil
        end,
    })
end

return M
