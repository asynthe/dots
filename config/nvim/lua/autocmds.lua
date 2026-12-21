require "nvchad.autocmds"

-- Remember folds and cursor position per file (saved as views in ~/.local/state/nvim/view).
vim.o.viewoptions = "folds,cursor"

local function real_file(buf)
  return vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) ~= ""
end

local views = vim.api.nvim_create_augroup("remember_view", { clear = true })

vim.api.nvim_create_autocmd({ "BufWinLeave", "BufWritePost" }, {
  group = views,
  callback = function(ev)
    if real_file(ev.buf) then
      vim.cmd "silent! mkview"
    end
  end,
})

vim.api.nvim_create_autocmd("BufWinEnter", {
  group = views,
  callback = function(ev)
    if real_file(ev.buf) then
      vim.cmd "silent! loadview"
    end
  end,
})
