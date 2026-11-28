{ config, settings, lib, ... }:

let
  c = config.lib.stylix.colors.withHashtag;
  cursor = config.home.pointerCursor;

  # named workspaces from the per-host map, sorted by number. niri shows them in declaration order.
  ws = config.host.persistentWorkspaces;
  workspaces = lib.concatMapStrings (n: ''
    workspace "${n}" { open-on-output "${lib.head ws.${n}}"; }
  '') (lib.sort (a: b: lib.toInt a < lib.toInt b) (lib.attrNames ws));
in
{
  # per-host workspace map, filled by hosts/<host>/home.nix next to its monitor layout.
  options.host.persistentWorkspaces = lib.mkOption {
    type = lib.types.attrsOf (lib.types.listOf lib.types.str);
    default = { };
    description = "workspace number to outputs, niri named workspaces and one ashell pill color per output";
  };

  # per-host niri lines (outputs, host-only startup programs), set in hosts/<host>/home.nix.
  options.host.niriConfig = lib.mkOption {
    type = lib.types.lines;
    default = "";
    description = "kdl appended to the generated niri config";
  };

  # generated entry point, includes the hand-written configs/niri/config.kdl by absolute path.
  # that file is not in the store, niri reloads it on save without a rebuild.
  # blocks below the include override it, so only nix-derived values live here.
  config = {
    xdg.configFile."niri/config.kdl".text = ''
      include "${settings.repoPath}/configs/niri/config.kdl"

      ${workspaces}

      layout {
          border {
              active-color "${c.base0F}"
              inactive-color "${c.base02}"
              urgent-color "${c.base08}"
          }
      }

      cursor {
          xcursor-theme "${cursor.name}"
          xcursor-size ${toString cursor.size}
      }

      // software drawing, the default vulkan path wakes ~300 times a second on nvidia.
      spawn-at-startup "sh" "-c" "ICED_BACKEND=tiny-skia exec ashell"
      // wallpaper file stays out of the repo (licensing), the glob takes any png/jpg/jpeg.
      spawn-at-startup "sh" "-c" "swaybg -m fill -i \"$(ls ${config.home.homeDirectory}/Pictures/wallpaper.* 2>/dev/null | head -n1)\""
      // clipboard history, skips file manager copies (they land as a useless path/uri).
      spawn-at-startup "sh" "-c" "wl-paste --watch sh -c 'wl-paste --list-types | grep -q gnome-copied-files || cliphist store'"

      ${config.host.niriConfig}
    '';
  };
}
