# bound to herdr keys, starts things next to the focused pane in its folder.
#   spawn shell     a shell beside the focused pane, right if wide, below if tall
#   spawn agent     same, running claude
# herdr hands custom commands HERDR_ACTIVE_PANE_ID / _CWD.
h="${HERDR_BIN_PATH:-herdr}"
pane="${HERDR_ACTIVE_PANE_ID:?run from a herdr key}"
cwd="${HERDR_ACTIVE_PANE_CWD:-$PWD}"

split() { # split <pane> <right|down> <ratio> -> new pane id
  "$h" pane split "$1" --direction "$2" --ratio "$3" --cwd "$cwd" "${@:4}" | jq -r .result.pane.pane_id
}

# cells are ~2x taller than wide, so wide means width/2 > height
smart_split() {
  local w hh dir
  read -r w hh < <("$h" pane layout --pane "$pane" |
    jq -r --arg p "$pane" '.result.layout.panes[] | select(.pane_id == $p) | "\(.rect.width) \(.rect.height)"')
  if [ $((w / 2)) -gt "$hh" ]; then dir=right; else dir=down; fi
  split "$pane" "$dir" 0.5 --focus
}

case "${1:?shell or agent}" in
  shell) smart_split >/dev/null ;;
  agent) # named helper: project's restore fallback covers it, its repair leaves it alone
    p="$(smart_split)"; "$h" pane rename "$p" helper >/dev/null; "$h" pane run "$p" claude >/dev/null ;;
  *) echo "shell or agent" >&2; exit 2 ;;
esac
