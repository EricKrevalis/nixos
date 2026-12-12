# prefix t and t in the picker: yazi in a floating pane from the pane's folder (home/tmux.nix, tx.sh),
# walk into the project folder and press q. esc or Q cancel, nothing happens.
# else project opens it or switches to it (project.sh). esc from yazi's picker config (home/yazi.nix)
tmp="$(mktemp)"
YAZI_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}/yazi-picker" yazi --cwd-file="$tmp"
dir="$(cat "$tmp")"
rm -f "$tmp"
[ -n "$dir" ] || exit 0 # esc and Q quit without writing
exec project "$dir"
