require "nvchad.options"

-- add yours here!

local o = vim.o
-- o.cursorlineopt ='both' -- to enable cursorline!

-- Folding via treesitter (markdown: by heading section). Files open unfolded.
o.foldmethod = "expr"
o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
o.foldtext = "" -- show the folded line with its normal highlighting
o.foldlevel = 99
o.foldlevelstart = 99
