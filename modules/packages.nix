{ settings, lib, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    neovim
    git
    fuzzel # launcher
    trashy # recoverable delete
    wl-clipboard # wayland clipboard tools
    libnotify # notify-send for scripted notifications
    grim # wayland screenshot capture
    slurp # region selector, pairs with grim
    satty # screenshot annotation
    playerctl # media key control (MPRIS)
    swaybg # wallpaper, started by niri
    swayimg # image viewer
    xarchiver # archive manager, thunar right-click frontend
    p7zip # 7z and zip backend xarchiver calls (maintained 17.06 fork)
    unrar # rar extraction backend (nonfree)
    unzip # zip extraction
    zip # zip creation
    # second browser, hardened out of the box, firefox stays the default.
    # wrapped like nixpkgs' firefox: one profile across updates and rollbacks, not one per store path.
    (symlinkJoin {
      name = "mullvad-browser";
      paths = [ mullvad-browser ];
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/mullvad-browser \
          --set MOZ_LEGACY_PROFILES 1 \
          --set MOZ_ALLOW_DOWNGRADE 1
      '';
    })
    btop # resource monitor tui, themed config in home/btop.nix
    cliphist # clipboard history, the watcher and picker keybind are home-side
    claude-code
    fd # faster friendlier find, backs the fzf widgets and telescope find-files
    ripgrep # fast grep, backs telescope live-grep
    tree # directory listing as a tree
    jq # json on the command line, reads niri msg -j and nix eval --json output
    # global toolchains for scratch files, projects pin their own via devShells.
    # python comes from the home-side jupyter env.
    rustc
    cargo
    clippy
    gcc
    nodejs # also runs the markdown-preview.nvim server
  ];

  nixpkgs.config.allowUnfree = true;
  # only list, a second one in another module replaces it.
  # zotero's bundled firefox esr 140, end of life 2026-10-13. exact version, the next zotero bump fails here.
  nixpkgs.config.permittedInsecurePackages =
    lib.optionals settings.work [ "firefox-esr-140-bin-unwrapped-140.17.0esr" ];

  # keep man pages, skip the nixos manual rebuild and the html/info trees.
  documentation = {
    nixos.enable = false;
    doc.enable = false;
    info.enable = false;
  };
}
