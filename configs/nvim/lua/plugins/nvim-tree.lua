-- file tree as a left sidebar, only on demand. oil keeps opening dirs.
return {
  "nvim-tree/nvim-tree.lua",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  lazy = false, -- `nvim +NvimTreeOpen` from the project command needs it at startup
  opts = {
    hijack_netrw = false, -- dirs stay oil's
    disable_netrw = false,
    view = { side = "left", width = 32 },
    update_focused_file = { enable = true }, -- tree jumps to the open file
    filters = { dotfiles = false, git_ignored = false },
    filesystem_watchers = { enable = true }, -- files an agent creates show up on their own
    actions = { change_dir = { restrict_above_cwd = true } }, -- tree root never goes above nvim's cwd, the project root
    on_attach = function(bufnr)
      local api = require("nvim-tree.api")
      api.config.mappings.default_on_attach(bufnr)
      -- default ctrl+k shows file info, would block ctrl+k navigation out of the tree
      pcall(vim.keymap.del, "n", "<C-k>", { buffer = bufnr })
    end,
  },
  keys = {
    { "<leader>t", "<cmd>NvimTreeToggle<cr>", desc = "file tree" },
    { "<leader>T", "<cmd>NvimTreeFindFile<cr>", desc = "file tree, at this file" },
  },
}
