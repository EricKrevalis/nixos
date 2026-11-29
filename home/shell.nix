{ settings, lib, ... }:
{
  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    defaultKeymap = "viins"; # vi mode, each prompt starts in insert
    # rebuild shortcuts through nh (modules/nix.nix). flake path spelled out, windows of the running ghostty
    # don't see NH_FLAKE until the next login. no #attr, nh builds nixosConfigurations.<hostname>.
    shellAliases = {
      nrs = "nh os switch ${settings.repoPath}";
      nrb = "nh os boot ${settings.repoPath}";
      # nvim with the tree, the editor pane command of configs/herdr/project.sh.
      # shadows neovim-remote's nvr, not installed here.
      nvr = "nvim +NvimTreeOpen";
    };
    initContent = lib.mkMerge [
      ''
        export PATH="$HOME/.local/bin:$PATH"
        # esc switches to normal mode after 10 ms instead of 400
        KEYTIMEOUT=1
        # plain insert mode stops these at the spot of the last esc, the emacs versions don't
        bindkey -M viins '^?' backward-delete-char
        bindkey -M viins '^H' backward-delete-char
        bindkey -M viins '^W' backward-kill-word
        bindkey -M viins '^U' backward-kill-line

        # copies flake.nix and .envrc from the devshell template into the current dir.
        # turns direnv on for it.
        initDev() {
          nix flake init -t ${settings.repoPath}#devshell && direnv allow
        }
      ''
      # z jumps by frecency, cd stays the builtin.
      (lib.mkAfter ''
        eval "$(zoxide init zsh)"
      '')
    ];
  };

  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    # the nerd-font-symbols preset is the bulk of the config, kept as data in configs/starship.
    # refresh it after a starship upgrade: starship preset nerd-font-symbols > that file.
    # the tweaks below override it, recursiveUpdate's second arg wins on conflict.
    settings = lib.recursiveUpdate
      (builtins.fromTOML (builtins.readFile ../configs/starship/nerd-font-symbols.toml))
      {
        add_newline = false;    # no blank line between prompts, keeps it compact
        command_timeout = 1000; # ms before a slow module is skipped, avoids prompt stalls
        # » arrow, the names resolve through stylix's injected base16 palette.
        character = {
          success_symbol = "[»](green)";
          error_symbol = "[»](red)";
          vimcmd_symbol = "[«](yellow)"; # zsh normal mode
        };
        # symbols inherit their module's style, and bold smears them.
        # drop bold from every module shown, colors are the starship defaults minus the weight.
        directory.style = "cyan";
        git_branch.style = "purple";
        git_commit.style = "green";
        git_state.style = "yellow";
        git_status.style = "red";
        git_metrics = { added_style = "green"; deleted_style = "red"; };
        hostname.style = "dimmed green";
        username = { style_user = "yellow"; style_root = "red"; };
        nix_shell.style = "blue";
        package.style = "208";
        cmd_duration.style = "yellow";
        jobs.style = "blue";
        memory_usage.style = "white dimmed";
        shlvl.style = "yellow";
        sudo.style = "blue";
        container.style = "red dimmed";
        direnv.style = "orange";
        docker_context.style = "blue";
        # language and tool modules.
        c.style = "149";
        cpp.style = "149";
        golang.style = "cyan";
        lua.style = "blue";
        nodejs.style = "green";
        python.style = "yellow";
        rust.style = "red";
        typst.style = "blue";
      };
  };

  programs.zoxide = {
    enable = true;
    enableZshIntegration = false; # init by hand in initContent, must run after starship
  };

  # fuzzy finder. fd backs the widgets, so Ctrl+T and Alt+C honor .gitignore and skip hidden files.
  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
    defaultCommand = "fd --type f";
    fileWidget.command = "fd --type f";
    changeDirWidget.command = "fd --type d";
    defaultOptions = [ "--height 40%" "--layout reverse" "--border" ];
  };

  # a repo's .envrc loads its devShell on cd, unloads on leave.
  # nix-direnv caches the shell, instant re-entry, safe from gc.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # claude-code fullscreen (alternate-screen) renderer, the declarative equivalent of /tui fullscreen.
  home.sessionVariables.CLAUDE_CODE_NO_FLICKER = "1";

  # NixOS defaults EDITOR to nano, this overrides it everywhere: git, crontab, yazi's file opener.
  home.sessionVariables.EDITOR = "nvim";
  home.sessionVariables.VISUAL = "nvim";
}
