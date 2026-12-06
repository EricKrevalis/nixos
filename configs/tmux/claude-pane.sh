# claude in a project's agent pane, started by nvim, project or a tmux restore.
# without an address from nvim it first waits for an nvim in this folder, 60s at most,
# claude then finds it on its own. --continue in a folder without a chat starts a new one.

# an nvim with claudecode for this folder is up: its lock file names it
nvim_here() {
  local f
  for f in "$HOME"/.claude/ide/*.lock; do
    [ -e "$f" ] || continue
    kill -0 "$(jq -r .pid "$f")" 2>/dev/null || continue
    jq -e --arg d "$PWD" 'any(.workspaceFolders[]; $d == . or ($d | startswith(. + "/")))' "$f" >/dev/null && return 0
  done
  return 1
}

if [ -z "${CLAUDE_CODE_SSE_PORT:-}" ]; then
  for _ in $(seq 120); do
    nvim_here && break
    sleep 0.5
  done
fi

# claude keeps its chats per folder, the path with every other character as -
chats=("$HOME/.claude/projects/${PWD//[^a-zA-Z0-9]/-}"/*.jsonl)
if [ "${1:-}" = --continue ] && [ ! -e "${chats[0]}" ]; then shift; fi
exec claude "$@"
