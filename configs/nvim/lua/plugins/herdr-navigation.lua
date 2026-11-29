-- ctrl+hjkl moves between splits, at a split edge into the next herdr pane.
-- outside herdr it stays a plain split move. herdr half in home/herdr.nix.
-- served from the nix-pinned copy, nothing to download.
return {
  "paulbkim-dev/vim-herdr-navigation",
  dir = vim.fn.stdpath("data") .. "/herdr-navigation", -- nix store copy symlinked in
  lazy = false,
  config = function(plugin)
    dofile(plugin.dir .. "/editor/nvim.lua") -- maps <C-h/j/k/l> in normal mode
  end,
}
