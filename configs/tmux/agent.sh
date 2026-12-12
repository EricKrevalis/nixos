# prefix a: the project's claude pane (title agent), like space ac in nvim (lua/config/panes.lua).
# shown in this tab: hidden, still running. hidden or in another tab: here, right over the full height.
# without one a new one continues the folder's last chat.
# $1 session, $2 pane, $3 project folder, from the key's format in home/tmux.nix
session="$1" pane="$2" dir="$3"
window="$(tmux display -p -t "$pane" '#{window_id}')"
shell="$(basename "${SHELL:-zsh}")"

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

agent="" shown="" running=""
while IFS=$'\t' read -r id title win cmd; do
  if [ "$title" = agent ]; then
    agent="$id" running="$cmd"
    [ "$win" = "$window" ] && shown=1
    break
  fi
done < <(tmux list-panes -s -t "$session" -F "#{pane_id}	#{pane_title}	#{window_id}	#{pane_current_command}")

if [ -n "$shown" ]; then
  hide "$agent"
  exit 0
fi
if [ -z "$agent" ]; then
  agent="$(tmux split-window -d -h -f -l 38% -t "$pane" -c "$dir" -P -F '#{pane_id}')"
  tmux select-pane -t "$agent" -T agent
  running="$shell"
else
  tmux join-pane -d -h -f -l 38% -s "$agent" -t "$pane"
fi
# the pane stays a shell after claude quits, claude starts in it again
if [ "$running" = "$shell" ]; then
  tmux send-keys -t "$agent" -l "claude-pane --continue"
  tmux send-keys -t "$agent" Enter
fi
tmux select-pane -t "$agent"
