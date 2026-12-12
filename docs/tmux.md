# tmux

one tmux session per project folder, the server as a user service, projects back after a restart or reboot.
this file only covers what differs from stock tmux and why. `prefix ?` lists every key with its note.

## where the bits live

- `home/tmux.nix`: options, plugins (resurrect, vim-tmux-navigator), the service, save timer and restore, the keys that call scripts, the `tmux` wrapper.
- `configs/tmux/tmux.conf`: the other keys, resize mode, copy mode, status bar, the hidden window. read after home-manager's settings and the plugins.
- `configs/tmux/*.sh`: project, tx (picker), newproject, close (+ close-save.lua), agent, editor, shell, claude-pane. built as commands by tmux.nix, their runtime deps listed there.
- nvim's half: `configs/nvim/lua/config/panes.lua` (claude and shell panes, space p), the navigator's nvim half loaded by path.

## server

- user service `tmux-server` with the desktop session. its panes carry WAYLAND_DISPLAY, the clipboard and the niri socket, also when the phone attaches first. a server started from ssh would have none of those.
- no restart on `nrs` (X-RestartIfChanged off), that would stop every nvim and claude. a new config needs prefix R.
- plain `tmux` without arguments runs `tx`. a plain `tmux` used to start its own server, sessions named 0, and the service then failed with "not a terminal".
- prefix R: the checks, a save, every nvim quits, the server stops, then it waits until systemd saw the stop before starting the service again. a start before that does nothing and the restart ends in "no sessions".
- no project left: the server exits (tmux's exit-empty).

## saving and restoring

- tmux-resurrect, saves in `~/.local/state/tmux/resurrect`. `@resurrect-processes` brings nvim back as `nvim +NvimTreeOpen`, claude as `claude-pane --continue`.
- `tmux-save` on stop and every 5 minutes, skipped while no project is open, so a failed restore never overwrites the last save.
- every close (x, X, Q, x in the picker) saves right after. without that a closed project came back on the next restore.
- `tmux-restore` after the start: waits up to 5s for the socket, restores if a save exists.

## projects

- `project [folder or zoxide query]`: finds a project by its folder (session_path), not its name. new ones: nvim with the tree left, shell under it (30%), claude right over the full height (38%).
- session names from the folder name, characters other than letters, digits, _ and - become -. a second folder of the same name gets its parent in front.
- claude-pane waits up to 60s for an nvim in the folder before claude starts. claude looks for nvim only once, at its own start (claudecode's lock file in `~/.claude/ide`), started first it would stay unconnected.
- `tx` / prefix p: the picker. fzf's `become` hands the command /dev/tty read only, tmux attach needs the terminal by its real path and writable, so `<>$tty` from `$(tty)`.

## pane titles

- `editor`, `agent`, `shell:<folder>`: nvim and the scripts find panes by these titles. `allow-set-title off` so programs can't rename them, prefix T (rename pane) unbound.
- extra panes from - | f w are titled `shell`, lazygit's `git`. else tmux shows the hostname.
- `g` only titles the pane it creates. a reused git tab keeps its titles, renaming the editor or claude pane there would break the lookup.
- each nvim leaves its socket in the pane option `@nvim`, close.sh reaches the nvims through it.

## the hidden window

- panes hidden by space s, space ac, prefix s and prefix a wait in a window named `hidden`, still running.
- out of the tab bar (window-status formats) and behind the real tabs: the after-new-window hook moves it to the end. tmux 3.8 runs no hook after break-pane, so ctrl+shift+1 to 9 open their new tab in front of it themselves.
- tab numbers, ctrl+shift+1 to 9 and the wheel over the tabs skip it. the picker still shows it.
- close.sh doesn't count it as a tab, the last real tab closes the project.

## close checks

- `close.sh` behind x, X, Q, R and x in the picker: unsaved nvim files, a working claude ("esc to interrupt" on its screen), running programs, an nvim stuck at a prompt (no answer within 2s).
- save all goes through `close-save.lua`: a file changed on disk since nvim read it, by claude for example, stays unsaved, a write would overwrite that change. then nothing closes and the popup lists it.
- every nvim quits on its own before the kill, no swap files left behind.
- popup text: one sentence per line, 40 characters at most, the popup is about 44 columns on the phone.

## keys

rules: stock tmux keys as the base, one key per action, no doubles. a stock key only goes when it doubles another one, does nothing useful here, or skips the checks. prefix ctrl+a is provisional, picked on enthium, recheck on the split keyboard.

own keys and changed stock keys, after prefix:

| key | does |
|---|---|
| `-` `\|` | split top/bottom, side by side, in the project root |
| `f` | floating shell in the project root, f in it closes it, a running program asks first. esc stays with zsh's vi mode |
| `e` | go to nvim. quit: started again with the tree. pane killed: a new one left |
| `s` | the project's shell like space S: shown here hides it, else under the editor or a new one |
| `a` | claude like space ac: shown here hides it, else here on the right or a new one. quit: started again |
| `x` | close the pane through the checks |
| `r` | resize mode: hjkl, HJKL bigger, ctrl+hjkl still move, esc/enter/q leave, other keys do nothing |
| ctrl+shift+1 to 9 | pane to that tab beside its focused pane, past the last tab a new one, a pane alone stays |
| `w` | new tab in the project root |
| `g` | lazygit tab in the project root, reused |
| `X` | close the tab through the checks, the last one closes the project |
| `p` | projects picker: j/k, l unfolds, h folds, enter goes, x closes, t new, q cancels |
| `t` | new project: yazi as a float, q or W opens, esc or Q cancels |
| `Q` / `R` | close the project / restart tmux, through the checks |
| `q` | detach |
| `c` / `b` | copy mode / paste the last copy |

no prefix: ctrl+hjkl and ctrl+\ move across nvim splits and tmux panes (vim-tmux-navigator), ctrl+shift+hjkl swaps panes. the status bar shows the main keys while the prefix is down.

ghostty sends ctrl+shift with the shifted key (modifyOtherKeys): tmux sees `C-S-H`, not `C-S-h`, and ctrl+shift+1 as `C-S-!`, ctrl+shift+2 as `C-S-@` and so on (eurkey, us symbols). the binds use those names. `extended-keys on` plus the extkeys terminal feature for ghostty make it work, claude's shift+enter needs the same. ghostty's own ctrl+shift+j (write screen to file) is unbound in `home/ghostty.nix`.

stock keys removed:
- splits and floats `"` `%` `*` tab shift+tab `F`: - | f do it.
- `&` `d` `0` `n` alt+n alt+p `'` `.` `l` `L` `(` `)`: X, q, tabs by number, the picker.
- `o` `;` `!` `{` `}` `m` `M`: ctrl+hjkl, ctrl+shift+hjkl, ctrl+shift+1 to 9.
- `s` `w` `D` `C` `=` `#`: tmux 3.8's own lists, s and w crashed on a kill.
- `,` `$` `T`: renaming. a renamed pane breaks the lookup by title.
- space alt+1 to 7 `E` ctrl+o alt+o: layouts and rotating mess up the project layout.
- `<` `>` and every right click menu: their kill and respawn skip the checks.
- ctrl/alt/shift+arrows, delete, pgup, ctrl+z, `i`, `[` `]`, ctrl+r ctrl+s (resurrect), prefix ctrl+l (clear screen, `clear` does it), middle click paste, ctrl+drag (new float).
- `@` stays (float or tile a pane), alt+drag still moves floats.

## yazi in tmux

- prefix t runs yazi in a floating pane, not a popup. yazi asks the terminal questions at start and on resume, a popup can't pass the answers, yazi then waits 5s to quit.
- the picker's yazi has its own config (`~/.config/yazi-picker`, home/yazi.nix): esc cancels.
- W quits yazi first, then `y` runs project. with yazi still running while the project took the focus, its terminal answers landed in nvim as keys (layout changed, thunar opened) and the next quit waited 5s.
- in a yazi keymap, shell then quit in one run quits before the shell ran. W uses `shell --orphan '...; ya emit quit'`.

## copy

- c opens copy mode, v selects, y copies, like nvim. space and enter removed.
- tmux's default set-clipboard external: y also lands in the system clipboard through ghostty, Mod+C keeps the history. that's why tmux's own lists of copies are gone, b pastes the last one.
- middle click pastes nothing, same as in ghostty and gtk.

## claude settings

- `home/claude.nix` uses mutableSettings: a setting removed in nix stays in `~/.claude/settings.json`, delete it there by hand. herdr's startup hook went that way.

## testing changes

- the live server never reloads on nrs. test on a second server: build home-files, `tmux -L test -f <built tmux.conf>`, attach it inside `script` and write keys into that.
- keys as ghostty sends them: ctrl+shift+h `\e[27;6;72~`, ctrl+shift+1 `\e[27;6;33~`.
- run-shell jobs get TMUX of their own server, so scripts behind keys hit the test server, not the live one.
- that test terminal never answers yazi's questions, every yazi quit there waits 5s. yazi timing only in ghostty.
