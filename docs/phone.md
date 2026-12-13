# phone

tmux and claude from the iphone, same projects as at the desk.

## how it fits

- phone: tailscale app + an ssh app (webssh). nothing else.
- tailscale is the private network between my devices. ssh is closed on the lan, the phone reaches the desktop only through the tailnet.
- the ssh app logs in with a key made on the phone, then `tx` picks a project and attaches to the same server as the desk. a window takes the size of the terminal used last.
- a desk terminal on the same project shows the phone's work live.
- closing the app leaves everything running. reconnect, `tx`, back where i was.
- the tmux server is a user service started at login, so its panes have the desktop's display, clipboard and niri socket whoever attaches first. `tx` from the phone starts that service too, never a server of its own. a server started from an ssh session would carry that session instead: no clipboard, no firefox previews, `SSH_*` set in every pane.

## the app

webssh: no data collected, no account, free covers one saved connection, esc/tab/ctrl/arrows bar, ships a nerd font, mosh. needs ios 26.
fallback: secure shellfish (secure enclave keys, ads in the free tier).

## on the phone

- new line in claude: `\` then return. ctrl+j moves to the pane below (vim-tmux-navigator).
- scrolling claude: ctrl+o opens the transcript, `{` `}` jump between prompts, ctrl+u ctrl+d half pages, `/` search, `q` back.
- ctrl+a R: checks for unsaved nvim files, a working claude and running programs, then restarts tmux through the service. attached terminals leave tmux, `tx` attaches again.
- full stop, rare, no checks: `systemctl --user stop tmux-server`. `tx` starts it again with the saved projects.

## what the repo does

- `modules/network.nix`: sshd with keys only, my user only.
- `hosts/desktop/configuration.nix`: the phone's public key, only from the phone's tailnet addresses, terminal only.
- `home/login-watch.nix`: a notification for every remote login, kept in the list after the session ends.
- `home/tmux.nix`: the `tmux-server` user service, the restart behind ctrl+a R. notes in `docs/tmux.md`.
- tailscale itself: `modules/optional/work.nix`.

## checking who was in

- notifications: one entry per login in ashell's list.
- `journalctl -u sshd`: every login and refused attempt.
- `last`: login history.
- `loginctl list-sessions`: open sessions right now.
- `tmux list-clients`: terminals attached to tmux right now.
- tailscale admin console: when the phone was last online.

## tailscale policy

lives in the admin console (access controls), not in nix. the phone reaches ssh on the desktop and nothing else, the desktop reaches everything. tailscale ssh stays off. devices by address, tailscale warns against tags on phones.

## firewall

tailscale's own chain accepts tailnet traffic before the nixos firewall, so the tailscale policy is the only filter on the tailnet. narrowing `networking.firewall` on tailscale0 changes nothing.

## phone setup

1. tailscale app, same login as the desktop.
2. ssh app: generate an ed25519 key, send only the public key to the desktop (taildrop).
3. tailscale policy first, it's the only tailnet filter.
4. public key into `hosts/desktop/configuration.nix`, limited to the phone's tailnet addresses, `nrs`.
5. new connection to the desktop's tailnet ip (webssh doesn't know tailnet names), my user, the phone key.
6. first connect asks to trust the desktop: compare with `ssh-keygen -l -E md5 -f /etc/ssh/ssh_host_ed25519_key.pub`, then `tx`.

phone lost: remove the device in the admin console and its key from the repo, `nrs`.

## later

- mosh, only if dropped connections get annoying. needs `mosh-server` and a udp port range on tailscale0.
- post quantum key exchange once webssh offers it, sshd warns on each login until then.
