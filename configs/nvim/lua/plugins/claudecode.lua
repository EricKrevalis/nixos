-- claude code talks to this nvim: open file and selection, file adds, diffs to accept or reject here.
-- claude runs in its own herdr pane and connects on its own (home/claude.nix).
return {
  "coder/claudecode.nvim",
  lazy = false, -- its server starts with nvim, ready when claude starts
  opts = {
    terminal = { provider = "none" }, -- no claude terminal inside nvim
  },
  keys = {
    { "<leader>a", nil, desc = "claude" },
    { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "add this file" },
    { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "send selection" },
    {
      "<leader>as",
      "<cmd>ClaudeCodeTreeAdd<cr>",
      desc = "add file under cursor",
      ft = { "NvimTree", "oil" },
    },
    -- in a diff claude proposed: :w or <leader>aa accepts, :q or <leader>ad rejects
    { "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "accept diff" },
    { "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "reject diff" },
  },
}
