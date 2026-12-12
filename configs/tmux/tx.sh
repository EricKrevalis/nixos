# the project picker: prefix p in a popup, tx in any terminal, plain tmux too (home/tmux.nix).
# open projects, l shows a project's tabs and panes, h folds it. enter goes there, x closes it
# after close.sh's check, t walks yazi to a new one (newproject.sh).
# outside tmux the service starts first and brings the saved projects back, enter attaches.
# CLOSE, NEWPROJECT: commands set by home/tmux.nix

# rows for fzf: kind, session, target, text. kinds: p project, w tab, a pane.
# TX_OPEN: the projects shown open, one session id per line, for this picker only
list() {
  local sid name path wid wname pid title cmd
  while IFS=$'\t' read -r sid name path; do
    printf 'p\t%s\t%s\t%s  %s\n' "$sid" "$sid" "$name" "${path/#"$HOME"/\~}"
    grep -qxF "$sid" "$TX_OPEN" || continue
    while IFS=$'\t' read -r wid wname; do
      printf 'w\t%s\t%s\t  %s\n' "$sid" "$wid" "$wname"
      while IFS=$'\t' read -r pid title cmd; do
        printf 'a\t%s\t%s\t    %s  %s\n' "$sid" "$pid" "$title" "$cmd"
      done < <(tmux list-panes -t "$wid" -F "#{pane_id}	#{pane_title}	#{pane_current_command}")
    done < <(tmux list-windows -t "$sid" -F "#{window_id}	#{window_index} #{window_name}")
  done < <(tmux list-sessions -F "#{session_id}	#{session_name}	#{session_path}" 2>/dev/null)
}

# fzf runs this script again for its keys, with one of these first
case "${1:-}" in
  list)
    list
    exit 0
    ;;
  open)
    echo "$2" >>"$TX_OPEN"
    exit 0
    ;;
  fold)
    grep -vxF "$2" "$TX_OPEN" >"$TX_OPEN.new" || true
    mv "$TX_OPEN.new" "$TX_OPEN"
    exit 0
    ;;
  go)
    [ -n "${2:-}" ] || exit 0
    if [ -n "${TMUX:-}" ]; then exec tmux switch-client -t "$2"; fi
    exec tmux attach -t "$2"
    ;;
  new)
    # inside tmux a floating pane like prefix t, outside right here
    if [ -n "${TMUX:-}" ]; then
      exec tmux new-pane -c "$(tmux display -p '#{pane_current_path}')" -x 90% -y 90% -X 5% -Y 5% "$NEWPROJECT"
    fi
    exec "$NEWPROJECT"
    ;;
  close)
    [ -n "${3:-}" ] || exit 0
    case "$2" in p) kind=project ;; w) kind=tab ;; a) kind=pane ;; esac
    exec "$CLOSE" "$kind" "$3"
    ;;
esac

if [ -z "${TMUX:-}" ]; then systemctl --user start tmux-server; fi
TX_OPEN="$(mktemp)"
export TX_OPEN
trap 'rm -f "$TX_OPEN"' EXIT
self="$0"
# the terminal's own path: tmux attach refuses the name /dev/tty
tty="$(tty)" || tty=/dev/tty

# one sentence per line, 40 characters at most, the popup is about 44 columns wide on the phone.
# become hands over /dev/tty read only: tmux needs the terminal by its own path and writable (<>)
list | fzf --no-input --cycle --layout=reverse --no-info --border=none --pointer='>' \
  --delimiter='\t' --with-nth=4 --track --id-nth=3 \
  --header=$'enter goes there, l opens, h folds.\nx closes, t opens yazi for a new one.\nj/k to move, q to cancel.' --header-first \
  --bind 'j:down,k:up,q:abort,esc:abort' \
  --bind "l:execute-silent($self open {2})+reload($self list)" \
  --bind "h:execute-silent($self fold {2})+reload($self list)" \
  --bind "enter:become($self go {3} <>$tty)" \
  --bind "x:execute($self close {1} {3})+reload($self list)" \
  --bind "t:become($self new <>$tty)" || true
