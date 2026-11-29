# ctrl+b shift+q popup: lists what a restart would lose, then asks.
# unsaved buffers in every nvim, agents still working, programs running in panes.
# keys: hjkl or arrows move, enter picks the highlighted one, q or esc cancel.
# QUIT_SAVE: path of quit-save.lua, RESTART: the restart command, both set by home/herdr.nix
h="${HERDR_BIN_PATH:-herdr}"
run="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

panes="$("$h" pane list)"
spaces="$("$h" workspace list)"

# nvim as a pure remote client: no config, no screen, no input.
# in a terminal it prints setup codes into the answers
nv() { local t="$1"; shift; timeout "$t" nvim --clean --headless "$@" </dev/null; }

# "workspace label" for a pane id
where() {
  local w
  w="$(jq -r --arg p "$1" '.result.panes[] | select(.pane_id == $p) | .workspace_id' <<<"$panes")"
  jq -r --arg w "$w" '.result.workspaces[] | select(.workspace_id == $w) | .label // .workspace_id' <<<"$spaces"
}

# modified file buffers of the nvim listening on $1, one path per line, [no name] for unnamed.
# panels like the tree (buftype set) don't count. echo ends the last line, read drops it otherwise
# 2s limit: an nvim waiting at a prompt (swap warning, hit enter) answers nothing until then
unsaved_in() {
  nv 2 --server "$1" --remote-expr \
    'join(map(filter(getbufinfo({"bufmodified":1}),{_,b->getbufvar(b.bufnr,"&buftype")==""}),{_,b->empty(b.name)?"[no name]":fnamemodify(b.name,":~:.")}),"\n")' 2>/dev/null
  echo
}

# every nvim quits on its own before the stop, so no swap files stay behind.
# waits until their sockets are gone, 1s at most
close_nvims() {
  local s _
  for s in "${socks[@]}"; do nv 2 --server "$s" --remote-send '<C-\><C-n>:qa!<CR>' >/dev/null 2>&1 || true; done
  for _ in $(seq 50); do
    for s in "${socks[@]}"; do [ -S "$s" ] && { sleep 0.02; continue 2; }; done
    return 0
  done
}

# socket of the nvim with pid $1. the editor core is a child of the screen process,
# the socket is <appname>.<pid>.0 in the runtime dir
nvim_sock() {
  local c s
  for c in "$1" $(pgrep -P "$1"); do
    for s in "$run"/*."$c".0; do [ -S "$s" ] && { echo "$s"; return 0; }; done
  done
}

unsaved=() working=() running=() socks=() stuck=()
for p in $(jq -r '.result.panes[].pane_id' <<<"$panes"); do
  [ "$p" = "${HERDR_PANE_ID:-}" ] && continue # this script's own pane, when run in one
  loc="$(where "$p")"
  agent="$(jq -r --arg p "$p" '.result.panes[] | select(.pane_id == $p) | "\(.agent // "") \(.agent_status)"' <<<"$panes")"
  if [ "${agent%% *}" != "" ]; then
    if [ "${agent#* }" = working ]; then working+=("$loc: ${agent%% *}"); fi
    continue # agents keep their conversation, herdr resumes them
  fi
  info="$("$h" pane process-info --pane "$p" | jq -c .result.process_info)"
  [ "$(jq -r '.foreground_process_group_id == .shell_pid' <<<"$info")" = true ] && continue
  while read -r pid name; do
    sock=""
    if [ "$name" = nvim ]; then sock="$(nvim_sock "$pid")"; fi
    if [ -n "$sock" ]; then
      socks+=("$sock")
      if ! nv 2 --server "$sock" --remote-expr 1 >/dev/null 2>&1; then
        stuck+=("$loc: nvim")
        continue
      fi
      while IFS= read -r f; do [ -n "$f" ] && unsaved+=("$loc: $f"); done < <(unsaved_in "$sock")
    else
      running+=("$loc: $name")
    fi
  done < <(jq -r '.foreground_processes[] | "\(.pid) \(.name)"' <<<"$info")
done

# one sentence per line, 40 characters at most, the popup is about 44 columns wide on the phone
report="restart herdr?"$'\n\n'"all panes close and herdr starts again."$'\n'"workspaces and claude chats come back."$'\n'"afterwards, type herdr to get back in."
list() { local t="$1"; shift; [ $# -gt 0 ] && report+=$'\n\n'"$t"$'\n'"$(printf '  %s\n' "$@")"; return 0; }
list "waiting for your answer, check first:" "${stuck[@]}"
list "unsaved changes:" "${unsaved[@]}"
list "agents still working:" "${working[@]}"
list "these programs will stop:" "${running[@]}"
report+=$'\n\n'"j/k to move, enter to pick, q to cancel."

if [ ${#unsaved[@]} -gt 0 ]; then
  opts=("cancel" "save all and restart" "restart without saving")
else
  opts=("cancel" "restart")
fi

# runs outside herdr through systemd-run, the server stop also ends this popup.
# the service brings the server back with the desktop session's environment
restart() { systemd-run --user --collect --quiet --unit=herdr-restart "$RESTART"; }

choice="$(printf '%s\n' "${opts[@]}" | fzf --no-input --height=100% --border=none --layout=reverse --no-info --header="$report" \
  --header-first --pointer='>' --bind 'j:down,k:up,l:down,h:up,q:abort')" || exit 0

case "$choice" in
  "save all and restart")
    # quit-save.lua: "check" finds files changed on disk, "save" saves the rest and
    # answers with what it could not save
    lua() { nv 3 --server "$1" --remote-expr "luaeval('dofile(\"$QUIT_SAVE\")(_A)', '$2')"; }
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
      printf "couldn't save these, herdr stays open:\n"; printf '  %s\n' "${left[@]}"
      printf '\neverything else is saved.\npress any key to close.'; read -rsn1; exit 0
    fi
    close_nvims; restart ;;
  restart | "restart without saving") close_nvims; restart ;;
esac
