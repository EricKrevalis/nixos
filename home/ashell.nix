{ config, lib, pkgs, ... }:

# ashell, the bar and notification daemon, started from home/niri.nix.
let
  colors = config.lib.stylix.colors;
  c = colors.withHashtag;

  # base00 at 60% brightness, the bar one step darker than the windows so its contents stand out.
  darken = factor: channel: lib.fixedWidthString 2 "0" (lib.toLower (lib.toHexString (builtins.floor (lib.toInt channel * factor + 0.5))));
  barBackground = "#" + lib.concatMapStrings (ch: darken 0.6 colors."base00-rgb-${ch}") [ "r" "g" "b" ];

  # niri workspace patch, see the file: app icons keyed by workspace id (upstream fix, drop once released),
  # trailing empty workspace hidden until focused or filled, pill color by focus instead of windows.
  # written against 0.12.1, warns on any other version. what to drop: docs/maintenance.md, local patches.
  patchedFor = "0.12.1";
  ashell =
    lib.warnIf (pkgs.ashell.version != patchedFor)
      "ashell is ${pkgs.ashell.version}, modules/patches/ashell-niri-workspaces.patch targets ${patchedFor}. see docs/maintenance.md, local patches."
      (
        pkgs.ashell.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ ../modules/patches/ashell-niri-workspaces.patch ];
        })
      );

  # monitors this host places workspaces on, one workspace color each.
  outputs = lib.unique (map lib.head (lib.attrValues config.host.persistentWorkspaces));

  # hand-written layout from the repo plus the stylix colors. ashell has no include, so nix writes the whole file.
  ashellConfig = lib.recursiveUpdate (builtins.fromTOML (builtins.readFile ../configs/ashell/config.toml)) {
    appearance = {
      background_color = barBackground;
      text_color = c.base05;
      # same as the niri border on the focused window.
      primary_color = c.base0F;
      success_color = c.base0B;
      warning_color = c.base0A;
      danger_color = c.base08;
      # indexed by niri output order, a monitor past the end of the list takes primary_color.
      workspace_colors = lib.replicate (lib.length outputs) c.base0A;
    };
  };
in
{
  home.packages = [ ashell ];

  xdg.configFile."ashell/config.toml".source =
    (pkgs.formats.toml { }).generate "ashell-config.toml" ashellConfig;
}
