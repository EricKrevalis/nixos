-- claude code talks to this nvim: open file and selection, file adds, diffs to accept or reject here.
-- claude runs in a tmux pane next to nvim, opened and hidden by the keys below (lua/config/panes.lua).
local panes = require("config.panes")

return {
  "coder/claudecode.nvim",
  lazy = false, -- its server starts with nvim, ready when claude starts
  opts = {
    port_range = panes.port(),
    terminal = { provider = panes.agent },
  },
  keys = {
    { "<leader>a", nil, desc = "claude" },
    { "<leader>ac", panes.claude(), desc = "claude, show or hide" },
    { "<leader>aC", panes.claude(true), desc = "claude, new pane in this file's folder" },
    { "<leader>an", panes.claude_fresh(""), desc = "claude, new chat" },
    { "<leader>ar", panes.claude_fresh(" --resume"), desc = "claude, pick an older chat" },
    { "<leader>aq", "<cmd>ClaudeCodeClose<cr>", desc = "claude, close the pane" },
    { "<leader>ai", panes.reconnect, desc = "claude, reconnect" },
    { "<leader>al", panes.point_at_line, desc = "claude, point at this line" },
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
