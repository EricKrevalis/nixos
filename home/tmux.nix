{ pkgs, lib, ... }:

let
  tmux = lib.getExe pkgs.tmux;
  resurrect = "${pkgs.tmuxPlugins.resurrect}/share/tmux-plugins/resurrect/scripts";

  # ctrl+hjkl across nvim splits and tmux panes. one copy for both halves,
  # the nvim half loaded by lua/plugins/tmux-navigation.lua.
  navigator = pkgs.vimPlugins.vim-tmux-navigator;

  script = name: runtimeInputs: extra:
    pkgs.writeShellApplication {
      inherit name runtimeInputs;
      text = extra + builtins.readFile ../configs/tmux/${name}.sh;
    };

  project = script "project" [ pkgs.tmux pkgs.zoxide pkgs.systemd pkgs.coreutils ] "";
  claude-pane = script "claude-pane" [ pkgs.jq pkgs.coreutils ] "";
  close = script "close" [ pkgs.tmux pkgs.neovim pkgs.fzf pkgs.coreutils ]
    "CLOSE_SAVE=${../configs/tmux/close-save.lua}\nSAVE=${resurrect}/save.sh\n";

  # every 5 minutes and when the server stops. skipped while no project is open,
  # so a failed restore doesn't overwrite the last save
  save = pkgs.writeShellApplication {
    name = "tmux-save";
    runtimeInputs = [ pkgs.tmux ];
    text = ''
      [ -n "$(tmux list-sessions 2>/dev/null)" ] || exit 0
      tmux run-shell "${resurrect}/save.sh quiet"
    '';
  };

  # waits for the server's socket, then brings back the projects of the last save
  restore = pkgs.writeShellApplication {
    name = "tmux-restore";
    runtimeInputs = [ pkgs.tmux pkgs.coreutils ];
    text = ''
      for _ in $(seq 50); do
        tmux list-sessions >/dev/null 2>&1 && break
        sleep 0.1
      done
      if [ -e "$HOME/.local/state/tmux/resurrect/last" ]; then
        tmux run-shell "${resurrect}/restore.sh"
      fi
    '';
  };
in
{
  # terminal multiplexer, one session per project (configs/tmux/project.sh). nvim opens and hides
  # claude and shell panes next to itself (lua/config/panes.lua).
  programs.tmux = {
    enable = true;
    terminal = "tmux-256color";
    keyMode = "vi";
    mouse = true; # wheel scrolls, click picks a pane, borders drag
    focusEvents = true; # nvim notices files claude changed
    escapeTime = 10; # esc reaches nvim at once
    historyLimit = 50000;
    baseIndex = 1;
    plugins = [
      {
        plugin = pkgs.tmuxPlugins.resurrect;
        # nvim comes back with the tree, claude through claude-pane
        extraConfig = ''
          set -g @resurrect-dir "~/.local/state/tmux/resurrect"
          set -g @resurrect-processes '"~neovim-unwrapped->nvim +NvimTreeOpen" "~bin/claude->claude-pane --continue"'
        '';
      }
    ];
    extraConfig = builtins.readFile ../configs/tmux/tmux.conf + ''
      run-shell ${navigator}/vim-tmux-navigator.tmux
      # lists unsaved nvim files, a working claude and running programs, then asks
      bind Q display-popup -E -w 70% -h 60% ${lib.getExe close}
    '';
  };

  # the server as a user service with the desktop session, so its panes carry the desktop's display,
  # clipboard and niri socket even when the phone attaches first. no restart on switch, that would
  # stop every claude and nvim.
  systemd.user.services.tmux-server = {
    Unit = {
      Description = "tmux server";
      After = [ "graphical-session.target" ];
      X-RestartIfChanged = false;
    };
    Service = {
      Environment = [ "TMUX_TMPDIR=%t" ]; # socket under the runtime dir, as secureSocket sets it for shells
      ExecStart = "${tmux} -D";
      ExecStartPost = lib.getExe restore;
      ExecStop = lib.getExe save;
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  systemd.user.services.tmux-save = {
    Unit.Description = "save the tmux projects";
    Service = {
      Type = "oneshot";
      Environment = [ "TMUX_TMPDIR=%t" ];
      ExecStart = lib.getExe save;
    };
  };
  systemd.user.timers.tmux-save = {
    Unit.Description = "save the tmux projects every 5 minutes";
    Timer.OnCalendar = "*:0/5";
    Install.WantedBy = [ "timers.target" ];
  };

  home.packages = [ project claude-pane ];

  # nvim half of the navigator, loaded by path like mkdp in nvim.nix
  xdg.dataFile."nvim/tmux-navigation".source = navigator;
}
