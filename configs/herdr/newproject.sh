# herdr popup: yazi starts in the focused pane's folder, walk into the project folder and press q.
# Q quits without a folder, nothing happens. else a project workspace for it (see project.sh).
start="${HERDR_ACTIVE_PANE_CWD:-$HOME}"
tmp="$(mktemp)"
yazi --cwd-file="$tmp" "$start"
dir="$(cat "$tmp")"
rm -f "$tmp"
[ -n "$dir" ] || exit 0 # Q quits without writing
exec project --no-attach "$dir"
