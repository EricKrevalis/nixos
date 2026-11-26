{ pkgs, lib, ... }:

{
  # gui editor next to nvim. theme and fonts come from stylix's zed target.
  programs.zed-editor = {
    enable = true;
    # wasm extensions from zed's registry, installed on first launch.
    extensions = [ "nix" "lua" "toml" "typst" "marksman" ];
    # merged into settings.json on every switch. keys not set here stay editable in the ui.
    userSettings = {
      vim_mode = true;
      relative_line_numbers = "enabled"; # same as nvim
      format_on_save = "off"; # on demand, like <leader>cf in nvim
      auto_update = false; # nix owns the version
      telemetry = {
        diagnostics = false;
        metrics = false;
      };
      # npm based servers zed fetches on its own run on the nix node, not a downloaded one.
      node = {
        path = lib.getExe pkgs.nodejs;
        npm_path = lib.getExe' pkgs.nodejs "npm";
      };
      # servers from home/nvim.nix first. zed's own native downloads are dynamically linked, they break on nixos.
      lsp = lib.recursiveUpdate
        (lib.genAttrs [
          "rust-analyzer"
          "clangd"
          "basedpyright"
          "ruff"
          "nixd"
          "lua-language-server"
          "bash-language-server"
          "marksman"
          "tinymist"
        ] (_: { binary.path_lookup = true; }))
        { nixd.settings.formatting.command = [ "nixfmt" ]; };
      # nixd is installed, nil isn't.
      languages.Nix.language_servers = [ "nixd" "!nil" "..." ];
    };
  };
}
