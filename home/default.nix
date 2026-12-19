{ settings, ... }:

# home entry point, every host imports this.
# one file per program, always on. optional/ holds the toggled modules.
{
  imports = [
    ./theme.nix # cursor, gtk dark, papirus icons
    ./shell.nix # zsh, starship, zoxide, fzf, direnv
    ./ssh.nix # one identity block per git host
    ./syncthing.nix # file sync user service
    ./git.nix # git config, delta, lazygit
    ./ghostty.nix # terminal
    ./fuzzel.nix # launcher
    ./wlogout.nix # power menu
    ./niri.nix # compositor config, named workspaces, startup programs
    ./ashell.nix # bar and notifications
    ./swaylock.nix # screen lock
    ./sunsetr.nix # night light
    ./login-watch.nix # notification on every remote login
    ./disk-health.nix # hourly red popup for smartd warnings, cleared at a prompt
    ./firefox.nix # default browser
    ./zathura.nix # pdf and epub reader
    ./mpv.nix # media player
    ./mime.nix # default apps, iso mounting
    ./satty.nix # screenshot annotation
    ./userdirs.nix # xdg dirs, usb automount
    ./tidal.nix # music streaming
    ./nvim.nix # editor tooling, treesitter, lsp, formatters
    ./zed.nix # gui editor, vim mode, lsp servers from nvim.nix
    ./jupyter.nix # notebooks
    ./yazi.nix # terminal file navigator, quitting y cds the shell there
    ./tmux.nix # terminal multiplexer, project sessions, ctrl+hjkl across nvim and panes
    ./claude.nix # claude code settings
    ./btop.nix # resource monitor config, package stays system-side
    ./bat.nix # cat with syntax highlighting
    ./nix-index.nix # package hint for unknown commands, comma
    ./tealdeer.nix # tldr pages
    ./optional/gaming.nix # mangohud
    ./optional/arkenfox.nix # hardened firefox profile
    ./optional/laptop.nix # brightness keys, performance profile menu
  ];

  home.username = settings.username;
  home.homeDirectory = "/home/${settings.username}";

  home.stateVersion = "26.05";
}
