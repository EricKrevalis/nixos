# prefix s: the project's shell pane (title shell:<project folder>), the same one as space S in nvim
# (lua/config/panes.lua). shown in this tab: hidden again. hidden or in another tab: under the editor,
# without the editor here under the focused pane. without one a new one. another folder's shell in
# this tab goes hidden, one shell under nvim like there.
# $1 session, $2 pane, $3 project folder, from the key's format in home/tmux.nix
session="$1" pane="$2" dir="$3"
title="shell:$dir"
window="$(tmux display -p -t "$pane" '#{window_id}')"

# hidden panes wait in a window named hidden, still running, as nvim hides them
hide() {
  local hidden=""
  while read -r id name; do
    if [ "$name" = hidden ]; then
      hidden="$id"
      break
    fi
  done < <(tmux list-windows -t "$session" -F '#{window_id} #{window_name}')
  if [ -n "$hidden" ]; then
    tmux join-pane -d -s "$1" -t "$hidden"
  else
    tmux break-pane -d -s "$1" -n hidden
  fi
}

want="" shown="" editor=""
while IFS=$'\t' read -r id t win; do
  if [ "$t" = "$title" ]; then
    want="$id"
    [ "$win" = "$window" ] && shown=1
  elif [ "$win" = "$window" ] && [ "$t" = editor ]; then
    editor="$id"
  elif [ "$win" = "$window" ] && [[ "$t" == shell:* ]]; then
    hide "$id"
  fi
done < <(tmux list-panes -s -t "$session" -F "#{pane_id}	#{pane_title}	#{window_id}")

if [ -n "$shown" ]; then
  hide "$want"
  exit 0
fi
target="${editor:-$(tmux display -p -t "$window" '#{pane_id}')}"
if [ -n "$want" ]; then
  tmux join-pane -v -l 30% -s "$want" -t "$target"
else
  want="$(tmux split-window -v -l 30% -t "$target" -c "$dir" -P -F '#{pane_id}')"
  tmux select-pane -t "$want" -T "$title"
fi
tmux select-pane -t "$want"
