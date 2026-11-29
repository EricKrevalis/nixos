# ctrl+b shift+q popup: lists what a server stop would lose, then asks.
# unsaved buffers in every nvim, claudes still working, programs running in panes.
# keys: hjkl or arrows move, enter picks the highlighted one, q or esc stay.
# QUIT_SAVE: path of quit-save.lua, set by home/herdr.nix
h="${HERDR_BIN_PATH:-herdr}"
run="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

panes="$("$h" pane list)"
spaces="$("$h" workspace list)"

# nvim as a pure remote client: no config, no screen, no input. in a terminal it would
# print its terminal setup codes, they ended up in the answers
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

report="quit herdr?"$'\n'"all panes close. layout, folders and claude"$'\n'"conversations come back on the next start."$'\n'"hjkl move, enter picks, q or esc stays."
list() { local t="$1"; shift; [ $# -gt 0 ] && report+=$'\n\n'"$t"$'\n'"$(printf '  %s\n' "$@")"; return 0; }
list "waiting at a prompt, answer it first, unsaved files unknown:" "${stuck[@]}"
list "unsaved:" "${unsaved[@]}"
list "claude still working:" "${working[@]}"
list "running, will be stopped:" "${running[@]}"

if [ ${#unsaved[@]} -gt 0 ]; then
  opts=("stay" "save all and quit" "quit without saving")
else
  opts=("stay" "quit")
fi

choice="$(printf '%s\n' "${opts[@]}" | fzf --no-input --height=100% --border=none --layout=reverse --no-info --header="$report" \
  --header-first --pointer='>' --bind 'j:down,k:up,l:down,h:up,q:abort')" || exit 0

case "$choice" in
  "save all and quit")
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
      printf 'not saved, herdr stays open:\n'; printf '  %s\n' "${left[@]}"
      printf '\neverything else is saved. any key closes this.'; read -rsn1; exit 0
    fi
    close_nvims; "$h" server stop ;;
  quit | "quit without saving") close_nvims; "$h" server stop ;;
esac
