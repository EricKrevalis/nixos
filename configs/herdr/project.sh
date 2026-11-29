# one herdr workspace per project dir: nvim with the tree left, shell under it, claude right.
# an existing workspace for the dir gets focused instead of built twice.
# after a server restart the editor panes are bare shells, nvim starts in them again,
# a claude pane whose resume fails gets a fresh claude.
# for an existing workspace it repairs: quit nvim or main claude come back, closed panes
# are split off again, a workspace without the layout gets it.
# focus always ends on the editor pane, cursor in the tree.
# outside herdr it attaches afterwards, inside herdr it just switches.
# usage: project [--no-attach] [dir | zoxide query]   (default: current dir)
# test knob: PROJECT_SESSION=name uses a separate herdr session
h() { herdr ${PROJECT_SESSION:+--session "$PROJECT_SESSION"} "$@"; }
editor_cmd="nvim +NvimTreeOpen"

attach=1
if [ "${1:-}" = "--no-attach" ]; then attach=0; shift; fi # popups have no HERDR_PANE_ID

arg="${1:-$PWD}"
if [ -d "$arg" ]; then
  dir="$(cd "$arg" && pwd)"
else
  dir="$(zoxide query -- "$@")" # not a dir, so a zoxide jump like z
fi
# workspace label: dir name, lowercase, only a-z 0-9 - _
label="$(basename "$dir" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9_\n-' '-')"

# pane named $2 in workspace $1
named() {
  h pane list | jq -r --arg w "$1" --arg n "$2" '.result.panes[] | select(.workspace_id == $w and .label == $n) | .pane_id' | head -n1
}

# pane $1 sits at its bare shell, nothing running in it
idle() {
  [ "$(h pane process-info --pane "$1" | jq -r '.result.process_info | .foreground_process_group_id == .shell_pid')" = true ]
}

# nvim back into an editor pane that sits at its bare shell
revive() {
  if idle "$1"; then h pane run "$1" "$editor_cmd" >/dev/null; fi
}

# a fresh claude into the main claude pane when it sits at its bare shell. herdr forgets the
# conversation id once claude exits, and --continue takes the newest one in the dir, often
# another pane's. old conversations: /resume inside claude
revive_claude() {
  if idle "$1"; then h pane run "$1" claude >/dev/null; fi
}

# after a restore herdr runs `claude --resume <id>` in each claude and helper pane.
# with nothing to resume claude exits with "No conversation found".
# those panes, and ones herdr didn't resume at all, get a fresh claude. watches panes $@,
# default every claude and helper pane, 10s at most
fix_claudes() {
  local p t text pending
  pending=" ${*:-$(h pane list | jq -r '[.result.panes[] | select(.label == "claude" or .label == "helper") | .pane_id] | join(" ")')} "
  sleep 1 # the resume command first, an old error on screen would trigger too early
  for t in $(seq 20); do
    for p in $pending; do
      idle "$p" || continue
      text="$(h pane read "$p" --lines 30 2>/dev/null | tr -d '\n')" # joined, narrow panes wrap mid word
      if grep -q "No conversation found" <<<"$text" || { [ "$t" -ge 4 ] && ! grep -q "claude --resume" <<<"$text"; }; then
        h pane run "$p" claude >/dev/null
        pending="${pending/ $p / }"
      fi
    done
    [ -z "${pending// /}" ] && return 0
    sleep 0.5
  done
}

# the standard layout around pane $1: it becomes the editor, claude right, shell under it
build() {
  local root="$1" agent shell
  # ratio is the share the split pane keeps
  agent="$(h pane split "$root" --direction right --ratio 0.7 --cwd "$dir" --no-focus | jq -r .result.pane.pane_id)"
  shell="$(h pane split "$root" --direction down --ratio 0.75 --cwd "$dir" --no-focus | jq -r .result.pane.pane_id)"
  h pane rename "$root" editor >/dev/null
  h pane rename "$shell" shell >/dev/null
  h pane rename "$agent" claude >/dev/null
  h pane run "$agent" claude >/dev/null
  h pane run "$root" "cd $(printf %q "$dir") && $editor_cmd" >/dev/null
}

# no focus by pane id in herdr: walk left, else up, from the focused pane until the editor has it.
# the editor is the top left pane, so the walk always ends there.
focus_editor() {
  local p="$1" cur _
  h tab focus "$(h pane get "$p" | jq -r .result.pane.tab_id)" >/dev/null
  for _ in $(seq 12); do
    cur="$(h pane list | jq -r '.result.panes[] | select(.focused) | .pane_id' | head -n1)"
    [ "$cur" = "$p" ] && return 0
    h pane focus --pane "$cur" --direction left >/dev/null 2>&1 ||
      h pane focus --pane "$cur" --direction up >/dev/null 2>&1 || return 0
  done
}

# server up, started headless if not. a fresh start restores the saved workspaces,
# their editor panes get nvim back.
restored=0
if ! h workspace list >/dev/null 2>&1; then
  restored=1
  setsid -f herdr ${PROJECT_SESSION:+--session "$PROJECT_SESSION"} server >/dev/null 2>&1
  for _ in $(seq 50); do h workspace list >/dev/null 2>&1 && break; sleep 0.1; done
  for w in $(h workspace list | jq -r '.result.workspaces[].workspace_id'); do
    e="$(named "$w" editor)"
    if [ -n "$e" ]; then revive "$e"; fi
  done
  (fix_claudes) </dev/null >/dev/null 2>&1 &
fi

ws="$(h workspace list | jq -r --arg l "$label" '.result.workspaces[] | select(.label == $l) | .workspace_id' | head -n1)"
if [ -n "$ws" ]; then
  h workspace focus "$ws" >/dev/null
  e="$(named "$ws" editor)"
  if [ -z "$e" ]; then
    # no layout in it (made by hand, or the editor pane closed): built into its pane
    # if that's the only one and a bare unnamed shell, else into a new tab
    only="$(h pane list | jq -r --arg w "$ws" '[.result.panes[] | select(.workspace_id == $w)]
      | if length == 1 and .[0].label == null then .[0].pane_id else "" end')"
    # the pane project runs in counts as bare: herdr's typing waits until project exits
    if [ -n "$only" ] && { [ "$only" = "${HERDR_PANE_ID:-}" ] || idle "$only"; }; then
      e="$only"
    else
      e="$(h tab create --workspace "$ws" --cwd "$dir" --focus | jq -r .result.root_pane.pane_id)"
    fi
    build "$e"
  else
    # repair: quit nvim or main claude come back, running ones stay as they are.
    # a closed claude or shell pane is split off the editor again
    c="$(named "$ws" claude)"
    if [ -z "$c" ]; then
      c="$(h pane split "$e" --direction right --ratio 0.7 --cwd "$dir" --no-focus | jq -r .result.pane.pane_id)"
      h pane rename "$c" claude >/dev/null
      h pane run "$c" claude >/dev/null
    elif [ "$restored" = 0 ]; then
      revive_claude "$c" # right after a restore herdr types its own resume there
    fi
    if [ -z "$(named "$ws" shell)" ]; then
      sh="$(h pane split "$e" --direction down --ratio 0.75 --cwd "$dir" --no-focus | jq -r .result.pane.pane_id)"
      h pane rename "$sh" shell >/dev/null
    fi
    # after a restore the loop above already typed nvim there. a second copy waits unread
    # behind the first, passes idle, and lands in the new nvim as tree keys (renamed .git once)
    if [ "$restored" = 0 ]; then revive "$e"; fi
  fi
  focus_editor "$e"
else
  build "$(h workspace create --cwd "$dir" --label "$label" --focus | jq -r .result.root_pane.pane_id)"
fi

# outside herdr: become its client in this terminal
if [ "$attach" = 1 ] && [ -z "${HERDR_PANE_ID:-}" ]; then
  exec herdr ${PROJECT_SESSION:+--session "$PROJECT_SESSION"}
fi
