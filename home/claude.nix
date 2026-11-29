{ config, pkgs, ... }:

let
  # herdr's claude integration, built the way `herdr integration install claude` writes it.
  # the hook reports each claude's conversation id to herdr, which resumes it after a server restart.
  herdrHook = pkgs.runCommand "herdr-claude-hook" { nativeBuildInputs = [ pkgs.herdr ]; } ''
    export HOME="$PWD/home"
    mkdir -p "$HOME/.claude"
    herdr integration install claude >/dev/null
    cp "$HOME/.claude/hooks/herdr-agent-state.sh" "$out"
    substituteInPlace "$out" --replace-fail python3 ${pkgs.python3}/bin/python3
  '';

  # the skill matching this herdr version: claude reads and drives other panes with it
  herdrSkill = pkgs.runCommand "herdr-skill" { nativeBuildInputs = [ pkgs.herdr ]; } ''
    herdr --skill > "$out"
  '';
in
{
  programs.claude-code = {
    enable = true;
    package = null; # claude-code from modules/packages.nix
    # merged into the existing settings.json, claude's own writes (model, effort, editor mode) stay
    mutableSettings = true;
    skills.herdr = herdrSkill;
    hooks."herdr-agent-state.sh" = herdrHook;
    # every claude connects to the nvim of its folder (claudecode.nvim) on its own, no /ide
    settings.env.CLAUDE_CODE_AUTO_CONNECT_IDE = "true";
    settings.hooks.SessionStart = [
      {
        matcher = "^(startup|resume|clear|compact|fork)$";
        hooks = [
          {
            type = "command";
            command = "bash '${config.home.homeDirectory}/.claude/hooks/herdr-agent-state.sh' session";
            timeout = 10;
          }
        ];
      }
    ];
  };
}
