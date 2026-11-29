{ pkgs, ... }:

let
  sunsetr = pkgs.sunsetr;
in
{
  # night light, fades by the sun's height over the coordinates in ~/.config/sunsetr/geo.toml.
  # geo.toml stays out of the repo, it holds a location. without it sunsetr exits with no coordinates.
  # `sunsetr geo` writes into geo.toml only when the file exists, sunsetr.toml here is read-only.
  # new machine: `touch ~/.config/sunsetr/geo.toml`, then `sunsetr geo`.
  # geo mode has no time offset. moving the longitude shifts the whole schedule, 15 degrees west is one hour later.
  xdg.configFile."sunsetr/sunsetr.toml".text = ''
    backend = "auto"
    transition_mode = "geo"
    smoothing = true
    startup_duration = 0.5
    shutdown_duration = 0.5
    night_temp = 1900
    day_temp = 6500
    # only the color warms, brightness stays.
    night_gamma = 100
    day_gamma = 100
    update_interval = "auto"
  '';

  # neutral colors until toggled back, the ashell button switches to this preset and back.
  # "off" is a reserved preset name in sunsetr.
  xdg.configFile."sunsetr/presets/neutral/sunsetr.toml".text = ''
    transition_mode = "static"
    static_temp = 6500
    static_gamma = 100
  '';

  systemd.user.services.sunsetr = {
    Unit = {
      Description = "sunsetr night light";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${sunsetr}/bin/sunsetr";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  home.packages = [
    sunsetr # status, geo and presets from the shell

    # feeds the ashell NightLight button: alt is "<preset> <period>", the icon regexes match on it.
    (pkgs.writeShellApplication {
      name = "nightlight-status";
      runtimeInputs = [ sunsetr pkgs.gnused ];
      text = ''
        follow() {
          preset=default
          period=day
          while IFS= read -r line; do
            p=$(printf '%s' "$line" | sed -n 's/.*"\(active_preset\|to_preset\)":"\([^"]*\)".*/\2/p')
            q=$(printf '%s' "$line" | sed -n 's/.*"\(period\|to_period\|target_period\)":"\([^"]*\)".*/\2/p')
            if [ -n "$p" ]; then preset=$p; fi
            if [ -n "$q" ]; then period=$q; fi
            printf '{"text":"","alt":"%s %s","tooltip":"night light: %s, %s"}\n' "$preset" "$period" "$preset" "$period"
          done
        }
        # sunsetr not up yet or restarted, follow again.
        while :; do
          sunsetr status --json --follow 2>/dev/null | follow || true
          sleep 5
        done
      '';
    })

    # same preset twice switches back to the sun schedule.
    (pkgs.writeShellApplication {
      name = "nightlight-toggle";
      runtimeInputs = [ sunsetr ];
      text = "exec sunsetr preset neutral";
    })
  ];
}
