{ ... }:

{
  programs.claude-code = {
    enable = true;
    package = null; # claude-code from modules/packages.nix
    # merged into the existing settings.json, claude's own writes (model, effort, editor mode) stay.
    # a setting removed here stays there too, delete it in the file by hand
    mutableSettings = true;
    # every claude connects to the nvim of its folder (claudecode.nvim) on its own, no /ide
    settings.env.CLAUDE_CODE_AUTO_CONNECT_IDE = "true";
    # no desktop notification when claude waits for input
    settings.preferredNotifChannel = "notifications_disabled";
  };
}
