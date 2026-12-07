local opt = vim.opt

opt.clipboard = "unnamedplus"

opt.number = false
opt.relativenumber = false
opt.signcolumn = "yes"
opt.termguicolors = true
opt.conceallevel = 1

opt.laststatus = 0
opt.ruler = false
opt.showmode = false
opt.showcmd = false

opt.mouse = "a"
opt.mousescroll = "ver:1"
opt.scrolloff = 0
opt.sidescrolloff = 0

opt.wrap = true
opt.showbreak = "→ "
opt.linebreak = true
opt.breakindent = true
opt.splitbelow = true
opt.splitright = true

opt.expandtab = true
opt.tabstop = 4
opt.shiftwidth = 4
opt.softtabstop = 4
opt.autoindent = true
opt.smartindent = true

opt.ignorecase = true
opt.smartcase = true
opt.hlsearch = true
opt.incsearch = true

opt.completeopt = "menu,menuone,noselect,popup"
opt.pumheight = 10

opt.timeoutlen = 500
opt.updatetime = 300

opt.synmaxcol = 300

opt.autoread = true
opt.undofile = true
opt.swapfile = false
opt.backup = false
opt.writebackup = false

vim.o.winborder = "rounded"
