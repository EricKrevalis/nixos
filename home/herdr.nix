{ pkgs, lib, ... }:

let
  # ctrl+hjkl across nvim splits and herdr panes. one pinned copy for both halves:
  # navigate.sh behind the herdr keys below, editor/nvim.lua loaded by lua/plugins/herdr-navigation.lua.
  navigation = pkgs.fetchFromGitHub {
    owner = "paulbkim-dev";
    repo = "vim-herdr-navigation";
    rev = "7873100eb47212269005c693effb2a844986b30f";
    hash = "sha256-clp3xPU7FfcfDookBI2SDSFQLygWke3gaG0RH2T7Jy0=";
  };

  # navigate.sh reads the pane from HERDR_PANE_ID, a herdr key command gets HERDR_ACTIVE_PANE_ID.
  # called directly instead of as a herdr plugin, so no plugin registry state.
  navigate = pkgs.writeShellApplication {
    name = "herdr-navigate";
    runtimeInputs = [ pkgs.jq ];
    text = ''HERDR_PANE_ID="''${HERDR_ACTIVE_PANE_ID:-}" exec bash ${navigation}/navigate.sh "$@"'';
  };

  script = name: runtimeInputs: extra:
    pkgs.writeShellApplication {
      inherit name runtimeInputs;
      text = extra + builtins.readFile ../configs/herdr/${name}.sh;
    };

  project = script "project" [ pkgs.herdr pkgs.jq pkgs.zoxide ] "";
  spawn = script "spawn" [ pkgs.herdr pkgs.jq ] "";
  newproject = script "newproject" [ pkgs.yazi project ] "";
  # stops the server, then starts it again as the service. the popup runs it outside herdr.
  restart = pkgs.writeShellApplication {
    name = "herdr-restart";
    runtimeInputs = [ pkgs.herdr pkgs.systemd pkgs.coreutils ];
    text = ''
      herdr server stop || true
      # waits for the old server to exit, 5s at most, else the service's check sees it and skips the start
      for _ in $(seq 50); do
        case "$(herdr status server)" in *"status: running"*) sleep 0.1 ;; *) break ;; esac
      done
      systemctl --user start herdr-server
    '';
  };

  quit = script "quit" [ pkgs.herdr pkgs.jq pkgs.fzf pkgs.neovim pkgs.procps pkgs.coreutils pkgs.systemd ]
    "QUIT_SAVE=${../configs/herdr/quit-save.lua}\nRESTART=${lib.getExe restart}\n";

  key = key: command: description: { inherit key command description; type = "shell"; };
  popup = key: command: description:
    { inherit key command description; type = "popup"; width = "80%"; height = "80%"; };
in
{
  # terminal multiplexer, one workspace per project (see configs/herdr/project.sh).
  # settings merged into a writable ~/.config/herdr/config.toml on switch, the settings screen (ctrl+b t)
  # can save. values set here win, ones only set on the screen stay. the server reloads on switch.
  programs.herdr = {
    enable = true;
    mutableSettings = true;
    settings = {
      onboarding = false;
      # ghostty's own 16 colors, so the stylix palette carries over
      theme = { name = "terminal"; auto_switch = false; };
      ui.copy_on_select = false; # like ghostty: selecting alone copies nothing
      update = {
        version_check = false; # updates come through nix
        manifest_check = true; # agent status patterns from herdr.dev, keeps status working when claude changes its screen
      };
      keys = {
        settings = "prefix+t"; # default prefix+s, s opens a shell
        command = [
          # direct, no prefix. nvim in focus gets the key and moves between its own splits first
          (key "ctrl+h" "${lib.getExe navigate} left" "navigate left (vim/herdr)")
          (key "ctrl+j" "${lib.getExe navigate} down" "navigate down (vim/herdr)")
          (key "ctrl+k" "${lib.getExe navigate} up" "navigate up (vim/herdr)")
          (key "ctrl+l" "${lib.getExe navigate} right" "navigate right (vim/herdr)")
          # new panes in the focused pane's folder, right if wide, below if tall
          (key "prefix+s" "${lib.getExe spawn} shell" "shell beside this pane")
          (key "prefix+a" "${lib.getExe spawn} agent" "claude beside this pane")
          # yazi: walk into a folder, q opens it as a project workspace, Q cancels
          (popup "prefix+d" (lib.getExe newproject) "new project from yazi")
          (popup "prefix+f" ''cd "''${HERDR_ACTIVE_PANE_CWD:-$HOME}" && exec "''${SHELL:-sh}"'' "floating shell")
          # lists unsaved nvim files, working claudes, running programs, then asks
          (popup "prefix+shift+q" (lib.getExe quit) "restart herdr, checks for unsaved work first"
            // { width = "70%"; height = "60%"; })
        ];
      };
    };
  };

  # the server as a user service with the desktop session, so its panes carry the desktop's display,
  # clipboard and niri socket even when the phone attaches first (docs/phone.md).
  # skipped when a herdr window already started a server, e.g. one opened after `systemctl --user stop herdr-server`.
  # no PartOf on graphical-session.target, running agents outlive a niri restart.
  # no restart on switch, that would stop every agent. a new herdr binary waits for the next restart
  # from the popup, `herdr status` shows server_binary_stale until then.
  systemd.user.services.herdr-server = {
    Unit = {
      Description = "herdr server";
      After = [ "graphical-session.target" ];
      X-RestartIfChanged = false;
    };
    Service = {
      ExecCondition = toString (pkgs.writeShellScript "herdr-no-server" ''
        ! ${lib.getExe pkgs.herdr} status server | ${lib.getExe pkgs.gnugrep} -q 'status: running'
      '');
      ExecStart = "${lib.getExe pkgs.herdr} server";
      Restart = "on-failure";
    };
    # not started at login, tmux runs the projects (home/tmux.nix). by hand: systemctl --user start herdr-server
  };

  # nvim half of the navigation, loaded by path like mkdp in nvim.nix
  xdg.dataFile."nvim/herdr-navigation".source = navigation;
}
