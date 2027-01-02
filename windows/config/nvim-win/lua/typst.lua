-- Typst books (sakuhin layout: NNNN_slug/book.typ + chapters/).
local M = {}

-- The nearest book.typ above the file, or the file itself.
function M.book(buf)
  local file = vim.api.nvim_buf_get_name(buf or 0)
  return vim.fs.find("book.typ", { upward = true, path = vim.fs.dirname(file) })[1] or file
end

-- Check chapters through their book, else helpers from style.typ show as errors.
function M.pin_main(client, buf)
  client:exec_cmd({
    title = "Pin main",
    command = "tinymist.pinMain",
    arguments = { vim.fn.fnamemodify(M.book(buf), ":p") },
  }, { bufnr = buf })
end

-- Save the clipboard image into the book's assets/ and insert it at the cursor.
function M.paste_image()
  local dir = vim.fs.dirname(M.book())
  vim.ui.input({ prompt = "Image name: " }, function(name)
    if not name or name == "" then
      return
    end
    name = name:gsub("%.png$", ""):gsub("[%s-]+", "_")
    local file = dir .. "/assets/" .. name .. ".png"
    if vim.uv.fs_stat(file) then
      return vim.notify(name .. ".png already exists", vim.log.levels.WARN)
    end
    vim.fn.mkdir(dir .. "/assets", "p")
    local script = "Add-Type -AssemblyName System.Windows.Forms;"
      .. "$i = [Windows.Forms.Clipboard]::GetImage(); if (-not $i) { exit 1 }; $i.Save($env:IMG)"
    local out = vim
      .system({ "powershell.exe", "-NoProfile", "-STA", "-Command", script }, { env = { IMG = file } })
      :wait()
    if out.code ~= 0 then
      vim.uv.fs_rmdir(dir .. "/assets") -- only goes away if it is empty
      return vim.notify("No image in the clipboard", vim.log.levels.WARN)
    end
    -- #pic comes from the book's style.typ; other books get a plain #image
    local style = dir .. "/style.typ"
    local has_pic = vim.uv.fs_stat(style) and table.concat(vim.fn.readfile(style), "\n"):find("#let pic(", 1, true)
    local up = vim.fs.dirname(vim.api.nvim_buf_get_name(0)) == dir and "" or "../"
    local line = has_pic and ('#pic("%s.png", caption: [])'):format(name)
      or ('#image("%sassets/%s.png")'):format(up, name)
    vim.api.nvim_put({ line }, "l", true, true)
  end)
end

function M.setup()
  local group = vim.api.nvim_create_augroup("typst_books", { clear = true })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = "typst",
    callback = function(ev)
      vim.opt_local.wrap = true
      vim.opt_local.linebreak = true
      vim.keymap.set("n", "<leader>np", M.paste_image, { buffer = ev.buf, desc = "Paste image into the book" })
    end,
  })
  vim.api.nvim_create_autocmd("LspAttach", {
    group = group,
    callback = function(ev)
      local client = vim.lsp.get_client_by_id(ev.data.client_id)
      if client and client.name == "tinymist" then
        M.pin_main(client, ev.buf)
      end
    end,
  })
end

return M
