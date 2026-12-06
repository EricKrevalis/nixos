# prefix Q popup: closes this project after a check.
# lists unsaved nvim files, a claude still working and programs running in its panes, then asks.
# keys: hjkl or arrows move, enter picks the highlighted one, q or esc cancel.
# CLOSE_SAVE: path of close-save.lua, SAVE: resurrect's save script, both set by home/tmux.nix
# the popup's own session: its TMUX variable names it, the key's format isn't expanded in a popup
session="$(tmux display -p '#{session_id}')"
name="$(tmux display -p -t "$session" '#{session_name}')"

# nvim as a pure remote client: no config, no screen, no input.
# in a terminal it prints setup codes into the answers
nv() {
  local t="$1"
  shift
  timeout "$t" nvim --clean --headless "$@" </dev/null
}

# modified file buffers of the nvim listening on $1, one path per line, [no name] for unnamed.
# panels like the tree (buftype set) don't count. echo ends the last line, read drops it otherwise
# 2s limit: an nvim waiting at a prompt (swap warning, hit enter) answers nothing until then
unsaved_in() {
  nv 2 --server "$1" --remote-expr \
    'join(map(filter(getbufinfo({"bufmodified":1}),{_,b->getbufvar(b.bufnr,"&buftype")==""}),{_,b->empty(b.name)?"[no name]":fnamemodify(b.name,":~:.")}),"\n")' 2>/dev/null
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

# nvims leave their address in their pane (@nvim, lua/config/panes.lua).
# the possibly empty address last, read would merge two tabs in a row
unsaved=() working=() running=() socks=() stuck=()
while IFS=$'\t' read -r pane command title sock; do
  if [ -n "$sock" ] && [ -S "$sock" ]; then
    socks+=("$sock")
    if ! nv 2 --server "$sock" --remote-expr 1 >/dev/null 2>&1; then
      stuck+=("$title: nvim")
      continue
    fi
    while IFS= read -r f; do [ -n "$f" ] && unsaved+=("$f"); done < <(unsaved_in "$sock")
  elif [ "$command" = claude ]; then
    if tmux capture-pane -p -t "$pane" | grep -q "esc to interrupt"; then working+=("$title"); fi
  else
    case "$command" in zsh | bash | sh | claude-pane) ;; *) running+=("$title: $command") ;; esac
  fi
done < <(tmux list-panes -s -t "$session" -F "#{pane_id}	#{pane_current_command}	#{pane_title}	#{@nvim}")

# one sentence per line, 40 characters at most, the popup is about 44 columns wide on the phone
report="close project $name?"$'\n\n'"its nvim, claude and shells stop."$'\n'"the claude chat stays saved."$'\n'"project in its folder opens it again."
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
  opts=("cancel" "save all and close" "close without saving")
else
  opts=("cancel" "close")
fi

# the kill and the save in one call, the server runs both even after this popup closed
close() {
  close_nvims
  tmux kill-session -t "$session" \; run-shell -b "$SAVE quiet"
}

choice="$(printf '%s\n' "${opts[@]}" | fzf --no-input --height=100% --border=none --layout=reverse --no-info --header="$report" \
  --header-first --pointer='>' --bind 'j:down,k:up,l:down,h:up,q:abort')" || exit 0

case "$choice" in
  "save all and close")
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
      printf "couldn't save these, nothing closed:\n"
      printf '  %s\n' "${left[@]}"
      printf '\neverything else is saved.\npress any key to close.'
      read -rsn1
      exit 0
    fi
    close
    ;;
  close | "close without saving") close ;;
esac
