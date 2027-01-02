# nvim-win

Windows-only NvChad config, separate from `config/nvim` (which stays as it is for NixOS).
It runs as its own app, so plugins and state live apart from plain `nvim`:

- config: `%LOCALAPPDATA%\nvim-win` -> this folder (linked by `windows\link.ps1`)
- data: `%LOCALAPPDATA%\nvim-win-data` (plugins, mason tools, shada)
- start it: `nvw` in PowerShell (sets `NVIM_APPNAME=nvim-win`)

## IDE

- LSP servers come from Mason (`:Mason`), the list is in `lua/configs/lspconfig.lua`;
  `:MasonInstallAll` installs the ones in `lua/plugins/init.lua`.
- Formatting: conform (`<leader>fm`), tools in `lua/configs/conform.lua`.
- Treesitter parsers build with gcc + tree-sitter CLI (both from winget).

## Notes

Notes are the `Desktop\git\notes` repo (obsidian.nvim workspace, Obsidian app can open it too).

| key | does |
| --- | --- |
| `<leader>nn` | find or create a note |
| `<leader>ns` | search text in notes |
| `<leader>np` | paste the clipboard image into `img/` |
| `<leader>ni` | show the image under the cursor |
| `<leader>nv` | preview in the browser (images included) |
| `<leader>nb` / `nl` / `no` | backlinks / links / table of contents |
| `<leader>nx` | toggle checkbox |
| `<leader>ng` | commit and push the notes repo |

Typst books: tinymist checks them, and `<leader>np` saves the clipboard image into the
book's `assets/` and inserts it (`lua/typst.lua`).

Images: snacks.nvim draws them with the kitty protocol, so run nvim in WezTerm.
WezTerm can't place images inside the text, so they open in a float at the cursor.
Needs ImageMagick (`magick`) for anything that isn't PNG.
