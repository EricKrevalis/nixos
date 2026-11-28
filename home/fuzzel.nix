{ config, lib, ... }:

let
  colors = config.lib.stylix.colors;
  # launcher border in the niri focus color.
  border = "${colors.base0F}ff";
in
{
  # rofi isn't installed, but stylix themes it anyway. fuzzel is the launcher here.
  stylix.targets.rofi.enable = false;

  programs.fuzzel = {
    enable = true;
    package = null; # fuzzel is installed system-wide, home-manager only writes the config
    # fuzzel runs Terminal=true apps in xterm by default, xterm isn't installed here.
    # the app's command goes after -e, into a new window of the running ghostty.
    settings.main = {
      terminal = "ghostty +new-window -e";
      # unset falls back to the literal theme named "default" (the cursor theme), not the desktop icon theme.
      "icon-theme" = "Papirus-Dark";
      # stylix drives the popup font size, forced here to grow only the launcher.
      font     = lib.mkForce "Atkinson Hyperlegible Next:size=14";
      lines    = 16;
      width    = 30; # keep this close to actual entry length, extra chars become dead space on the right
      # stops focus_follows_mouse from killing the launcher the moment the pointer leaves it.
      "exit-on-keyboard-focus-loss" = false;
      "horizontal-pad" = 80;
      "vertical-pad"   = 24;
      "inner-pad"      = 16;
      "letter-spacing" = 2;
      "line-height"    = 24; # taller rows per entry, on top of the outer padding
    };
    settings.border = {
      width  = 3;
      radius = 6;
    };
    # rest of the colors left to stylix's fuzzel target, border alone pulled off it.
    settings.colors.border = lib.mkForce border;
  };
}
