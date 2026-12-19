{ config, pkgs, lib, ... }:

let
  # smartd warnings (modules/storage.nix) not cleared yet: the journal after the cursor in $state/seen.
  # the prompt clears only up to the last warning it showed, later ones stay new.
  diskHealth = pkgs.writeShellApplication {
    name = "disk-health";
    runtimeInputs = [ pkgs.systemd pkgs.coreutils pkgs.gnugrep pkgs.gnused ];
    text = ''
      state="''${XDG_STATE_HOME:-$HOME/.local/state}/disk-health"
      mkdir -p "$state"
      args=(-u smartd -p warning -q --no-pager --no-hostname -o short --show-cursor)
      if [ -s "$state/seen" ]; then args+=("--after-cursor=$(cat "$state/seen")"); fi
      out=$(journalctl "''${args[@]}" || true)
      cursor=$(printf '%s\n' "$out" | sed -n 's/^-- cursor: //p')
      lines=$(printf '%s\n' "$out" | grep -v -e '^-- cursor: ' -e '^$' || true)
      n=$(printf '%s' "$lines" | grep -c . || true)

      if [ "$n" -eq 0 ]; then
        echo "No new disk warnings."
        sleep 2
        exit 0
      fi

      word=warnings
      if [ "$n" -eq 1 ]; then word=warning; fi
      echo "Clear the disk warning?"
      echo
      echo "smartd logged $n new $word, listed below."
      echo "y clears them, the popup stops."
      echo "Anything else keeps them, it comes back."
      echo
      printf '%s\n' "$lines"
      echo
      answer=""
      read -r -p "[y/N] " answer || true
      case "$answer" in
        y | Y)
          printf '%s\n' "$cursor" > "$state/seen"
          echo "Cleared."
          ;;
        *)
          echo "Kept, the popup comes back within the hour."
          ;;
      esac
      sleep 2
    '';
  };

  # red popup while warnings are not cleared, it stays until clicked (critical urgency).
  # a click opens the prompt above. the next run replaces an old popup instead of stacking a second one.
  diskHealthCheck = pkgs.writeShellApplication {
    name = "disk-health-check";
    runtimeInputs = [ pkgs.systemd pkgs.coreutils pkgs.gnugrep pkgs.libnotify config.programs.ghostty.package ];
    text = ''
      state="''${XDG_STATE_HOME:-$HOME/.local/state}/disk-health"
      mkdir -p "$state"
      args=(-u smartd -p warning -q --no-pager -o cat)
      if [ -s "$state/seen" ]; then args+=("--after-cursor=$(cat "$state/seen")"); fi
      n=$(journalctl "''${args[@]}" | grep -c . || true)
      if [ "''${n:-0}" -eq 0 ]; then exit 0; fi

      word=warnings
      if [ "$n" -eq 1 ]; then word=warning; fi
      notify=(-u critical -a "disk health" -A default=Review -p)
      if [ -s "$state/note" ]; then notify+=(-r "$(cat "$state/note")"); fi

      # first line the popup id, second the action once clicked. 55 min at most, the next hourly run takes over.
      timeout 55m notify-send "''${notify[@]}" "smartd logged $n new $word." "Click to review." |
        {
          id=""
          action=""
          read -r id || true
          if [ -n "$id" ]; then printf '%s\n' "$id" > "$state/note"; fi
          read -r action || true
          if [ "$action" = default ]; then ghostty +new-window -e ${lib.getExe diskHealth}; fi
        } || true
    '';
  };
in
{
  # by hand: `disk-health` shows the same prompt.
  home.packages = [ diskHealth ];

  systemd.user.services.disk-health-check = {
    Unit = {
      Description = "popup for smartd warnings not cleared yet";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service.ExecStart = lib.getExe diskHealthCheck;
  };

  # a minute after login, then every full hour. a run still waiting on its popup is not started twice.
  systemd.user.timers.disk-health-check = {
    Unit = {
      Description = "hourly check for smartd warnings";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Timer = {
      OnActiveSec = "1min";
      OnCalendar = "hourly";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
