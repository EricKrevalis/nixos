{ config, ... }:

let
  ghostty = config.programs.ghostty.package;
in
{
  # font and colors come from stylix's ghostty target (theme "stylix"), nerd font icons are built in.
  # windows open with `ghostty +new-window`, `-e cmd` for a command, all inside the one running ghostty.
  # +new-window goes over d-bus, which starts the service if it is down.
  programs.ghostty = {
    enable = true;
    settings = {
      window-decoration = "none";
      confirm-close-surface = false;
      # the service stays up with no window, so the next window opens at once.
      quit-after-last-window-closed = false;
      # no auto copy of a selection, no middle-click paste.
      copy-on-select = "none";
      middle-click-action = "ignore";
      # ctrl+enter goes to the program, fullscreen is niri's Mod+Shift+F.
      # ctrl+shift+j goes to tmux, it moves panes there.
      keybind = [
        "ctrl+enter=unbind"
        "ctrl+shift+j=unbind"
      ];
    };
  };

  # starts the service with the session, it opens no window until one is asked for.
  xdg.configFile."systemd/user/graphical-session.target.wants/app-com.mitchellh.ghostty.service".source =
    "${ghostty}/share/systemd/user/app-com.mitchellh.ghostty.service";

  # no built-in xfce helper for ghostty, so thunar's "open terminal here" needs this one.
  # +new-window hands over the folder it runs in as the working directory.
  xdg.dataFile."xfce4/helpers/ghostty.desktop".text = ''
    [Desktop Entry]
    Type=X-XFCE-Helper
    X-XFCE-Category=TerminalEmulator
    Name=Ghostty
    X-XFCE-Commands=ghostty +new-window
    X-XFCE-CommandsWithParameter=ghostty +new-window -e %s
  '';
  xdg.configFile."xfce4/helpers.rc".text = "TerminalEmulator=ghostty\n";
}
