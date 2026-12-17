# prefix x, X, Q and R popups and x in the picker (tx.sh): closes a pane, a tab, a project, or restarts
# tmux, after a check. lists unsaved nvim files, a claude still working and programs running in
# what stops, then asks. keys: hjkl or arrows move, enter picks the highlighted one, q or esc cancel.
# $1: pane, tab, project or restart. the project's last tab closes the project, the hidden one doesn't count.
# $2: the pane, tab or project from the picker, else the popup's own
# restart-run, the restart's second half: runs in the terminal after the popup closed, $2 the project to attach to
# CLOSE_SAVE: path of close-save.lua, SAVE: resurrect's save script, both set by home/tmux.nix
mode="${1:-project}"

# nvim as a pure remote client: no config, no screen, no input.
# in a terminal it prints setup codes into the answers
nv() {
  local t="$1"
  shift
  timeout "$t" nvim --clean --headless "$@" </dev/null
}

# modified file buffers of the nvim listening on $1, one path per line, [no name] for unnamed.
# panels like the tree (buftype set) don't count. echo ends the last line, read drops it otherwise.
# fails with no answer in 0.5s: an nvim waiting at a prompt (swap warning, hit enter) answers nothing until then
unsaved_in() {
  nv 0.5 --server "$1" --remote-expr \
    'join(map(filter(getbufinfo({"bufmodified":1}),{_,b->getbufvar(b.bufnr,"&buftype")==""}),{_,b->empty(b.name)?"[no name]":fnamemodify(b.name,":~:.")}),"\n")' 2>/dev/null || return
  echo
}

# every nvim quits on its own before the kill, so no swap files stay behind.
# waits until their sockets are gone, 1s at most
close_nvims() {
  local s _
  for s in "${socks[@]}"; do nv 2 --server "$s" --remote-send '<C-\><C-n>:qa!<CR>' >/dev/null 2>&1 || true; done
  for _ in $(seq 50); do
    for s in "${socks[@]}"; do [ -S "$s" ] && {
      sleep 0.02
      continue 2
    }; done
    return 0
  done
}

# the restart's second half, the popup already closed. saves while every nvim still runs so it
# comes back, closes them, stops the server and starts the service again. a failed save restarts
# nothing. no sessions left, so the service's own save on stop skips. the start waits until
# systemd saw the stop, a start before that does nothing
if [ "$mode" = restart-run ]; then
  echo "restarting tmux..."
  tmux run-shell "$SAVE quiet" || exec tmux attach -t "=${2:-}"
  socks=()
  while IFS= read -r s; do [ -n "$s" ] && [ -S "$s" ] && socks+=("$s"); done < <(tmux list-panes -a -F '#{@nvim}')
  close_nvims
  tmux kill-server
  n=0
  while systemctl --user is-active -q tmux-server && [ "$n" -lt 50 ]; do
    sleep 0.1
    n=$((n + 1))
  done
  systemctl --user start tmux-server
  tmux attach -t "=${2:-}" || tmux attach
  exit
fi

target=()
if [ -n "${2:-}" ]; then target=(-t "$2"); fi
# without a target the popup's own: its TMUX variable names it, the key's format isn't expanded in a popup
session="$(tmux display -p "${target[@]}" '#{session_id}')"
name="$(tmux display -p -t "$session" '#{session_name}')"
window="$(tmux display -p "${target[@]}" '#{window_id}')"
pane="$(tmux display -p "${target[@]}" '#{pane_id}')"
client=""
if [ "$mode" = restart ]; then client="$(tmux display -p '#{client_name}')"; fi

if [ "$mode" = tab ]; then
  others="$(tmux list-windows -t "$session" -F "#{window_id}	#{window_name}" | awk -F '\t' -v w="$window" '$1 != w && $2 != "hidden"' | wc -l)"
  [ "$others" -gt 0 ] || mode=project
fi

# the panes that stop: one pane, its tab, its project, or every project for a restart
case "$mode" in
  pane) scope=(-t "$pane" -f "#{==:#{pane_id},$pane}") ;;
  tab) scope=(-t "$window") ;;
  project) scope=(-s -t "$session") ;;
  restart) scope=(-a) ;;
esac

# nvims leave their address in their pane (@nvim, lua/config/panes.lua).
# the possibly empty address last, read would merge two tabs in a row.
# a restart names the project in front, the list spans all of them.
# every nvim asked at once, its answer in $tmp/<n>, <n>.stuck when it gave none
unsaved=() working=() running=() socks=() stuck=() ats=() titles=()
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
while IFS=$'\t' read -r pane project command title sock; do
  at=""
  [ "$mode" = restart ] && at="$project: "
  if [ -n "$sock" ] && [ -S "$sock" ]; then
    n=${#socks[@]}
    socks+=("$sock") ats+=("$at") titles+=("$title")
    { unsaved_in "$sock" >"$tmp/$n" || : >"$tmp/$n.stuck"; } &
  elif [ "$command" = claude ]; then
    if tmux capture-pane -p -t "$pane" | grep -q "esc to interrupt"; then working+=("$at$title"); fi
  else
    case "$command" in zsh | bash | sh | claude-pane) ;; *) running+=("$at$title: $command") ;; esac
  fi
done < <(tmux list-panes "${scope[@]}" -F "#{pane_id}	#{session_name}	#{pane_current_command}	#{pane_title}	#{@nvim}")
wait
for n in "${!socks[@]}"; do
  if [ -e "$tmp/$n.stuck" ]; then
    stuck+=("${ats[n]}${titles[n]}: nvim")
  else
    while IFS= read -r f; do [ -n "$f" ] && unsaved+=("${ats[n]}$f"); done <"$tmp/$n"
  fi
done

# one sentence per line, 40 characters at most, the popup is about 44 columns wide on the phone
case "$mode" in
  pane)
    report="close pane $(tmux display -p -t "$pane" '#{pane_title}')?"$'\n\n'"its program stops."
    verb=close
    ;;
  tab)
    report="close tab $(tmux display -p -t "$window" '#{window_name}')?"$'\n\n'"its nvim, claude and shells stop."
    verb=close
    ;;
  project)
    report="close project $name?"$'\n\n'"its nvim, claude and shells stop."$'\n'"the claude chat stays saved."$'\n'"project in its folder opens it again."
    verb=close
    ;;
  restart)
    report="restart tmux?"$'\n\n'"every nvim, claude and shell stops."$'\n'"the projects come back on their own."$'\n'"the claude chats stay saved."
    verb=restart
    ;;
esac
list() {
  local t="$1"
  shift
  [ $# -gt 0 ] && report+=$'\n\n'"$t"$'\n'"$(printf '  %s\n' "$@")"
  return 0
}
list "waiting for your answer, check first:" "${stuck[@]}"
list "unsaved changes:" "${unsaved[@]}"
list "claude still working:" "${working[@]}"
list "these programs will stop:" "${running[@]}"
report+=$'\n\n'"j/k to move, enter to pick, q to cancel."

if [ ${#unsaved[@]} -gt 0 ]; then
  opts=("cancel" "save all and $verb" "$verb without saving")
else
  opts=("cancel" "$verb")
fi

# the kill and the save in one call, the server runs both even after this popup closed.
# a restart hands this window straight to restart-run, so the popup closes on the pick
finish() {
  case "$mode" in
    pane)
      close_nvims
      tmux kill-pane -t "$pane" \; run-shell -b "$SAVE quiet"
      ;;
    tab)
      close_nvims
      tmux kill-window -t "$window" \; run-shell -b "$SAVE quiet"
      ;;
    project)
      close_nvims
      tmux kill-session -t "$session" \; run-shell -b "$SAVE quiet"
      ;;
    restart)
      tmux detach-client -t "$client" -E "$0 restart-run $(printf %q "$name")"
      ;;
  esac
}

choice="$(printf '%s\n' "${opts[@]}" | fzf --no-input --cycle --height=100% --border=none --layout=reverse --no-info --header="$report" \
  --header-first --pointer='>' --bind 'j:down,k:up,l:down,h:up,q:abort')" || exit 0

case "$choice" in
  "save all and $verb")
    # close-save.lua: "check" finds files changed on disk, "save" saves the rest and
    # answers with what it could not save
    lua() { nv 3 --server "$1" --remote-expr "luaeval('dofile(\"$CLOSE_SAVE\")(_A)', '$2')"; }
    for s in "${socks[@]}"; do lua "$s" check >/dev/null || true; done
    sleep 0.1
    left=()
    for s in "${socks[@]}"; do
      if out="$(lua "$s" save)"; then
        while IFS= read -r f; do [ -n "$f" ] && left+=("$f"); done <<<"$out"
      else
        left+=("an nvim did not answer, it may wait at a prompt")
      fi
    done
    if [ ${#left[@]} -gt 0 ]; then
      printf "couldn't save these, nothing stopped:\n"
      printf '  %s\n' "${left[@]}"
      printf '\neverything else is saved.\npress any key to close.'
      read -rsn1
      exit 0
    fi
    finish
    ;;
  "$verb" | "$verb without saving") finish ;;
esac
