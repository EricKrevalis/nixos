{ config, pkgs, ... }:

let
  colors = config.lib.stylix.colors;
  c = colors.withHashtag;
  font = config.stylix.fonts.sansSerif.name;

  # keyboard patch, see the file: hjkl and arrows step through the buttons and wrap, j/down next, k/up previous.
  # enter is the only confirm, q and esc quit, no single letter actions. every button column the same width.
  wlogout = pkgs.wlogout.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ../modules/patches/wlogout-hjkl.patch ];
  });

  # ashell's own glyphs from the nerd font (src/components/icons.rs), so the menu matches the bar.
  glyphs = {
    lock = "f033e";
    logout = "f05fd";
    suspend = "f0904";
    reboot = "f0450";
    shutdown = "f0425";
  };

  # one png per glyph, light on the plain buttons, dark on the focus fill.
  glyphScript = pkgs.writeText "wlogout-glyphs.py" ''
    import sys
    from fontTools.ttLib import TTFont
    from fontTools.pens.svgPathPen import SVGPathPen
    from fontTools.pens.boundsPen import BoundsPen

    font_path, name, codepoint, color, out = sys.argv[1:6]
    font = TTFont(font_path)
    glyph_set = font.getGlyphSet()
    glyph = glyph_set[font.getBestCmap()[int(codepoint, 16)]]
    bounds = BoundsPen(glyph_set)
    glyph.draw(bounds)
    x0, y0, x1, y1 = bounds.bounds
    path = SVGPathPen(glyph_set)
    glyph.draw(path)
    side = max(x1 - x0, y1 - y0) * 1.08
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    with open(out, "w") as f:
        f.write(
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{cx - side / 2} {-cy - side / 2} {side} {side}">'
            f'<path transform="scale(1,-1)" fill="{color}" d="{path.getCommands()}"/></svg>'
        )
  '';
  nerdFont = "${pkgs.nerd-fonts.symbols-only}/share/fonts/truetype/NerdFonts/Symbols/SymbolsNerdFontMono-Regular.ttf";
  icons = pkgs.runCommand "wlogout-icons"
    {
      nativeBuildInputs = [
        (pkgs.python3.withPackages (ps: [ ps.fonttools ]))
        pkgs.librsvg
      ];
    }
    ''
      mkdir -p $out
      ${builtins.concatStringsSep "\n" (
        builtins.attrValues (
          builtins.mapAttrs (name: cp: ''
            python3 ${glyphScript} ${nerdFont} ${name} ${cp} '${c.base05}' ${name}.svg
            python3 ${glyphScript} ${nerdFont} ${name} ${cp} '${c.base00}' ${name}-focus.svg
            rsvg-convert -w 256 -h 256 ${name}.svg -o $out/${name}.png
            rsvg-convert -w 256 -h 256 ${name}-focus.svg -o $out/${name}-focus.png
          '') glyphs
        )
      )}
    '';

  # no keybind field, the patch handles the keyboard. logout leaves the compositor, autologin starts it again.
  logout = "niri msg action quit --skip-confirmation";
  buttons = [
    { label = "lock"; text = "Lock"; action = "loginctl lock-session"; }
    { label = "logout"; text = "Logout"; action = logout; }
    { label = "suspend"; text = "Suspend"; action = "systemctl suspend"; }
    { label = "reboot"; text = "Reboot"; action = "systemctl reboot"; }
    { label = "shutdown"; text = "Shutdown"; action = "systemctl poweroff"; }
  ];
  layout = pkgs.writeText "wlogout-layout" (
    builtins.concatStringsSep "\n" (map builtins.toJSON buttons)
  );

  # mouse hover stays faint, the keyboard focus is what enter presses.
  style = pkgs.writeText "wlogout-style.css" ''
    * {
        background-image: none;
        box-shadow: none;
        font-family: "${font}";
        font-size: 15px;
    }

    window {
        background-color: rgba(${colors.base00-rgb-r}, ${colors.base00-rgb-g}, ${colors.base00-rgb-b}, 0.85);
    }

    button {
        color: ${c.base05};
        background-color: ${c.base01};
        border: 1px solid ${c.base02};
        border-radius: 6px;
        background-repeat: no-repeat;
        background-position: center 40%;
        background-size: 22%;
    }

    button:hover {
        background-color: ${c.base02};
    }

    button:focus {
        background-color: ${c.base0F};
        border-color: ${c.base05};
        color: ${c.base00};
        outline-style: none;
    }

    ${builtins.concatStringsSep "\n" (
      map (b: ''
        #${b.label} { background-image: url("${icons}/${b.label}.png"); }
        #${b.label}:focus { background-image: url("${icons}/${b.label}-focus.png"); }
      '') buttons
    )}
  '';
in
{
  # power menu, launched from Mod+Shift+e and the launcher entry.
  # margins sized for a 1080p output, five buttons in one row in the middle.
  home.packages = [
    (pkgs.writeShellApplication {
      name = "powermenu";
      text = ''
        exec ${wlogout}/bin/wlogout -l ${layout} -C ${style} -b 5 -c 10 -T 400 -B 400 -L 380 -R 380
      '';
    })
  ];

  # power menu in the launcher's app list, same command as the keybind.
  xdg.desktopEntries.power-menu = {
    name = "Power";
    exec = "powermenu";
    terminal = false;
    icon = "system-shutdown";
    categories = [ "System" ];
  };
}
