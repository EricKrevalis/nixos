-- markdown drawn in the buffer: headings, tables, checkboxes, code blocks.
-- the cursor line and insert mode show the raw text. grammars from nix (nvim.nix).
-- :RenderMarkdown toggle switches it off for the buffer.
return {
  "MeanderingProgrammer/render-markdown.nvim",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  ft = { "markdown" },
  opts = {},
}
