{ config, pkgs, ... }:

let
  # W: quits like q, then y opens the folder it landed in as a tmux project (project, home/tmux.nix).
  # yazi is gone before the project takes the focus, a running yazi's terminal answers would land in nvim
  keys = [
    # gw jumps straight to the work drive, alongside the stock gh/gc/gd goto binds.
    { on = [ "g" "w" ]; run = "cd /run/media/eric/work"; desc = "cd to the work drive"; }
    # the mark first, then quit: shell then quit in one run quits before the shell ran
    { on = "W"; run = "shell --orphan '[ -z \"$YAZI_PROJECT\" ] || touch \"$YAZI_PROJECT\"; ya emit quit'"; desc = "quit, open this folder as a tmux project"; }
  ];
in
{
  programs.yazi = {
    enable = true;
    enableZshIntegration = false; # own y below
    keymap.mgr.prepend_keymap = keys;
  };

  # y opens yazi, quitting cds the shell to wherever it landed. after W also the project there
  programs.zsh.initContent = ''
    y() {
      local tmp cwd
      tmp="$(mktemp -t yazi-cwd.XXXXX)"
      YAZI_PROJECT="$tmp.project" command yazi "$@" --cwd-file="$tmp"
      if cwd="$(<"$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then builtin cd -- "$cwd"; fi
      rm -f -- "$tmp"
      if [ -e "$tmp.project" ]; then
        rm -f -- "$tmp.project"
        project
      fi
    }
  '';

  # yazi for the tmux new-project picker (configs/tmux/newproject.sh): esc cancels there, the rest as above
  xdg.configFile."yazi-picker/keymap.toml".source = (pkgs.formats.toml { }).generate "keymap.toml" {
    mgr.prepend_keymap = [ { on = "<Esc>"; run = "quit --no-cwd-file"; desc = "cancel"; } ] ++ keys;
  };
  xdg.configFile."yazi-picker/theme.toml".source = config.xdg.configFile."yazi/theme.toml".source;

  # desktop Exec can't hold quotes or semicolons, this script runs the ghostty/zsh/y chain instead.
  home.packages = [
    (pkgs.writeShellApplication {
      name = "yazi-term";
      runtimeInputs = [ pkgs.ghostty ];
      text = ''ghostty +new-window -e zsh -ic 'y; exec zsh' '';
    })
  ];

  # packaged yazi.desktop runs the raw binary with no cd-on-quit, this entry runs the script instead.
  xdg.desktopEntries.yazi = {
    name = "Yazi File Manager"; # fuzzel default match fields are name and filename, not genericName
    icon = "system-file-manager"; # yazi ships no icon of its own, Papirus has none for it either
    exec = "yazi-term";
    terminal = false;
    categories = [ "System" "FileTools" "FileManager" ];
  };
}
