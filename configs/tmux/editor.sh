# prefix e: the project's nvim pane (title editor), in whichever tab it is. quit back to its shell,
# nvim starts there again. without one a new one left in this tab, beside claude's 38%.
# $1 session, $2 pane, $3 project folder, from the key's format in home/tmux.nix
session="$1" pane="$2" dir="$3"
editor="nvim +NvimTreeOpen" # as project.sh starts it

found="" running="" start=""
while IFS=$'\t' read -r id title cmd; do
  if [ "$title" = editor ]; then
    found="$id" running="$cmd"
    break
  fi
done < <(tmux list-panes -s -t "$session" -F "#{pane_id}	#{pane_title}	#{pane_current_command}")

if [ -z "$found" ]; then
  found="$(tmux split-window -h -b -f -l 62% -t "$pane" -c "$dir" -P -F '#{pane_id}')"
  tmux select-pane -t "$found" -T editor
  start=1
elif [ "$running" = "$(basename "${SHELL:-zsh}")" ]; then
  start=1
fi
if [ -n "$start" ]; then
  tmux send-keys -t "$found" -l "$editor"
  tmux send-keys -t "$found" Enter
fi
tmux select-window -t "$found"
tmux select-pane -t "$found"
