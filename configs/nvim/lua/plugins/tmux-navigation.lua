-- ctrl+hjkl moves between splits, at a split edge into the next tmux pane.
-- outside tmux it stays a plain split move. tmux half in home/tmux.nix.
-- served from the nix copy, nothing to download.
return {
  "christoomey/vim-tmux-navigator",
  dir = vim.fn.stdpath("data") .. "/tmux-navigation", -- nix store copy symlinked in
  lazy = false,
}
