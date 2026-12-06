# one tmux session per project folder: nvim with the tree left, shell under it, claude right.
# an open project gets switched to instead of built twice.
# outside tmux it attaches in this terminal, inside tmux it switches.
# usage: project [--nvim-session file] [dir | zoxide query]   (default: current folder)
#   --nvim-session: nvim loads that session file, for <leader>p in nvim
export TMUX_TMPDIR="${TMUX_TMPDIR:-${XDG_RUNTIME_DIR:-/run/user/$(id -u)}}" # where home/tmux.nix runs the server
editor="nvim +NvimTreeOpen"
nvim_session=""
if [ "${1:-}" = --nvim-session ]; then
  nvim_session="$2"
  editor="nvim -S $(printf %q "$nvim_session") +NvimTreeOpen '+wincmd p'"
  shift 2
fi

arg="${1:-$PWD}"
if [ -d "$arg" ]; then
  dir="$(cd "$arg" && pwd -P)"
else
  dir="$(zoxide query -- "$@")" # not a folder, so a zoxide jump like z
fi

# the server is the user service. start returns once the saved projects are back, so none gets built twice
if [ -z "${TMUX:-}" ]; then systemctl --user start tmux-server; fi

# the project's session: started in its folder
session=""
while IFS=$'\t' read -r id path; do
  if [ "$path" = "$dir" ]; then
    session="$id"
    break
  fi
done < <(tmux list-sessions -F "#{session_id}	#{session_path}")

editor_pane=""
if [ -z "$session" ]; then
  # named after the folder without . or :, a second folder of the same name gets its parent in front
  name="$(basename "$dir" | tr -c 'a-zA-Z0-9_\n-' '-')"
  if tmux has-session -t "=$name" 2>/dev/null; then
    name="$(basename "$(dirname "$dir")" | tr -c 'a-zA-Z0-9_\n-' '-')-$name"
  fi
  session="$(tmux new-session -d -P -F '#{session_id}' -s "$name" -c "$dir")"
  editor_pane="$(tmux display -p -t "$session" '#{pane_id}')"
  tmux select-pane -t "$editor_pane" -T editor
  tmux send-keys -t "$editor_pane" -l "$editor"
  tmux send-keys -t "$editor_pane" Enter
  # claude right over the full height, it waits for nvim, then continues the folder's last chat
  agent="$(tmux split-window -d -h -f -l 38% -t "$editor_pane" -c "$dir" -P -F '#{pane_id}')"
  tmux select-pane -t "$agent" -T agent
  tmux send-keys -t "$agent" -l "claude-pane --continue"
  tmux send-keys -t "$agent" Enter
  shell="$(tmux split-window -d -v -l 30% -t "$editor_pane" -c "$dir" -P -F '#{pane_id}')"
  tmux select-pane -t "$shell" -T "shell:$dir"
else
  while IFS=$'\t' read -r id title running; do
    if [ "$title" = editor ]; then
      editor_pane="$id"
      break
    fi
  done < <(tmux list-panes -s -t "$session" -F "#{pane_id}	#{pane_title}	#{pane_current_command}")
  if [ -n "$nvim_session" ]; then
    # editor pane at its shell: nvim starts there with the session. a running nvim already got
    # the files from <leader>p
    if [ -n "$editor_pane" ] && [ "${running:-}" = "$(basename "${SHELL:-zsh}")" ]; then
      tmux send-keys -t "$editor_pane" -l "$editor"
      tmux send-keys -t "$editor_pane" Enter
    else
      rm -f "$nvim_session"
    fi
  fi
fi

# lands on the editor, also when a hidden pane's window was the last one shown
if [ -n "$editor_pane" ]; then
  tmux select-window -t "$editor_pane"
  tmux select-pane -t "$editor_pane"
fi
if [ -n "${TMUX:-}" ]; then
  tmux switch-client -t "$session"
else
  exec tmux attach -t "$session"
fi
