{ pkgs, lib, ... }:

let
  # one notification per remote login (ssh, see modules/network.nix), from logind's session signals.
  # stays on screen until the session ends, then turns into a normal entry with the times.
  loginWatch = pkgs.writeShellApplication {
    name = "login-watch";
    runtimeInputs = [ pkgs.glib pkgs.systemd pkgs.libnotify pkgs.jq pkgs.gnused pkgs.coreutils ];
    text = ''
      # tailnet device name next to the address, plain address without tailscale
      device() {
        local name=""
        if command -v tailscale >/dev/null; then
          name=$(tailscale whois --json "$1" 2>/dev/null | jq -r '.Node.ComputedName // empty' || true)
        fi
        if [ -n "$name" ]; then printf '%s (%s)' "$name" "$1"; else printf '%s' "$1"; fi
      }

      # open remote sessions: logind session id to notification id, who and since when
      declare -A note who since

      gdbus monitor --system --dest org.freedesktop.login1 --object-path /org/freedesktop/login1 |
        while IFS= read -r line; do
          new=$(printf '%s' "$line" | sed -n "s/.*\.SessionNew ('\([^']*\)'.*/\1/p")
          gone=$(printf '%s' "$line" | sed -n "s/.*\.SessionRemoved ('\([^']*\)'.*/\1/p")

          if [ -n "$new" ]; then
            remote=$(loginctl show-session "$new" -p Remote --value 2>/dev/null || true)
            [ "$remote" = yes ] || continue
            user=$(loginctl show-session "$new" -p Name --value 2>/dev/null || true)
            host=$(loginctl show-session "$new" -p RemoteHost --value 2>/dev/null || true)
            who[$new]="$user from $(device "$host")"
            since[$new]=$(date +%H:%M)
            note[$new]=$(notify-send -p -t 0 -a login-watch "remote login" "''${who[$new]}, since ''${since[$new]}" || true)
          fi

          if [ -n "$gone" ] && [ -n "''${who[$gone]:-}" ]; then
            notify-send -r "''${note[$gone]:-0}" -a login-watch "remote session ended" \
              "''${who[$gone]}, ''${since[$gone]} to $(date +%H:%M)" || true
            unset "note[$gone]" "who[$gone]" "since[$gone]"
          fi
        done
    '';
  };
in
{
  systemd.user.services.login-watch = {
    Unit = {
      Description = "notifications for remote logins";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = lib.getExe loginWatch;
      Restart = "always";
      RestartSec = 5;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
