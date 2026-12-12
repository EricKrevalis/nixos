{ ... }:

{
  # named workspaces, all on the built-in screen.
  host.persistentWorkspaces = {
    "1" = [ "eDP-1" ]; "2" = [ "eDP-1" ]; "3" = [ "eDP-1" ]; "4" = [ "eDP-1" ]; "5" = [ "eDP-1" ];
  };

  # niri leaves the power key alone, logind ignores it (configuration.nix).
  host.niriConfig = ''
    input {
        disable-power-key-handling
    }
  '';
}
