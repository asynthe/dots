require "nvchad.options"

local o = vim.o

-- Folding via treesitter (markdown: by heading section). Files open unfolded.
o.foldmethod = "expr"
o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
o.foldtext = ""
o.foldlevel = 99
o.foldlevelstart = 99

-- Markdown notes: wrap long lines at word boundaries, hide link/emphasis syntax.
vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.conceallevel = 2
  end,
})

-- Use PowerShell 7 for :! and :terminal
if vim.fn.executable "pwsh" == 1 then
  o.shell = "pwsh"
  o.shellcmdflag = "-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -Command "
    .. "[Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new();"
    .. "$PSDefaultParameterValues['Out-File:Encoding']='utf8';"
  o.shellredir = '2>&1 | %%{ "$_" } | Out-File %s; exit $LastExitCode'
  o.shellpipe = '2>&1 | %%{ "$_" } | Tee-Object %s; exit $LastExitCode'
  o.shellquote = ""
  o.shellxquote = ""
end

-- tree-sitter CLI defaults to MSVC's cl.exe on Windows; build parsers with gcc (WinLibs) instead.
if not vim.env.CC and vim.fn.executable "gcc" == 1 then
  vim.env.CC = "gcc"
end
