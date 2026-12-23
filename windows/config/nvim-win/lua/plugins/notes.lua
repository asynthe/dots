local notes = require "notes"

return {
  -- Images (kitty protocol: WezTerm shows them in a float at the cursor)
  {
    "folke/snacks.nvim",
    lazy = false,
    priority = 900,
    opts = {
      image = {
        enabled = true,
        doc = { inline = true, float = true, max_width = 80, max_height = 40 },
      },
    },
    keys = {
      {
        "<leader>ni",
        function()
          require("snacks").image.hover()
        end,
        desc = "Show image under cursor",
      },
    },
  },

  -- Headings, code blocks, checkboxes and tables drawn in the buffer
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown" },
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
    opts = {
      heading = {
        icons = { "# ", "## ", "### ", "#### ", "##### ", "###### " },
        backgrounds = { "", "", "", "", "", "" },
      },
      code = {
        disable_background = true,
        language_icon = false,
        language_name = false,
        border = "thin",
        above = "─",
        below = "─",
        language_border = "─",
      },
      bullet = { icons = { "-", "-", "-", "-" } },
    },
  },

  -- Browser preview with images
  {
    "iamcco/markdown-preview.nvim",
    cmd = { "MarkdownPreview", "MarkdownPreviewStop", "MarkdownPreviewToggle" },
    ft = { "markdown" },
    build = function()
      vim.fn["mkdp#util#install"]()
    end,
    keys = {
      { "<leader>nv", "<cmd>MarkdownPreviewToggle<CR>", ft = "markdown", desc = "Preview in browser" },
    },
  },

  -- [[links]], backlinks, image paste, note search over the notes repo
  {
    "obsidian-nvim/obsidian.nvim",
    version = "*",
    ft = "markdown",
    cmd = "Obsidian",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>nn", "<cmd>Obsidian quick_switch<CR>", desc = "Find or create note" },
      { "<leader>ns", "<cmd>Obsidian search<CR>", desc = "Search notes" },
      { "<leader>nb", "<cmd>Obsidian backlinks<CR>", desc = "Backlinks" },
      { "<leader>nl", "<cmd>Obsidian links<CR>", desc = "Links in note" },
      { "<leader>no", "<cmd>Obsidian toc<CR>", desc = "Table of contents" },
      { "<leader>nx", "<cmd>Obsidian toggle_checkbox<CR>", desc = "Toggle checkbox" },
      { "<leader>np", "<cmd>Obsidian paste_img<CR>", desc = "Paste image" },
      { "<leader>nr", "<cmd>Obsidian rename<CR>", desc = "Rename note" },
      { "<leader>ng", notes.sync, desc = "Commit and push notes" },
    },
    opts = {
      legacy_commands = false,
      workspaces = { { name = "notes", path = notes.dir } },
      attachments = { folder = "img" },
      note_id_func = function(title, dir)
        return require("obsidian.builtin").title_id(title, dir)
      end,
      picker = { name = "telescope.nvim" },
      ui = { enable = false }, -- render-markdown draws instead
    },
  },
}
