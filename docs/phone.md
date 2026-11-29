# phone

herdr and claude from the iphone, same session as at the desk.

## how it fits

- phone: tailscale app + webssh. nothing else.
- tailscale is the private network between my devices. port 22 is closed on the lan, the phone reaches the desktop only through the tailnet.
- webssh logs in with a key made on the phone, then `herdr` attaches to the same server as the desk. narrow screen, so herdr switches to its single column layout. the desktop window keeps its size.
- `herdr` on the desktop joins the same session, the phone's work shows up there live.
- closing webssh leaves everything running. reconnect, `herdr`, back where i was.
- the herdr server is a user service started at login, so its panes have the desktop's display, clipboard and niri socket whoever attaches first. a server started from an ssh session would carry that session instead: no clipboard, no firefox previews, `SSH_*` set in every pane.
- the herdr ios app is not used. it only talks to herdr-core, not to herdr tui, so none of my agents would show up there.

## the app

webssh: no data collected, no account, free covers one saved connection (the desktop is the only one), esc/tab/ctrl/arrows bar, ships a nerd font, mosh. needs ios 26.
fallback: secure shellfish (secure enclave keys, ads in the free tier).

## on the phone

- new line in claude: `\` then return. ctrl+j is herdr's pane navigation.
- scrolling claude: ctrl+o opens the transcript, `{` `}` jump between prompts, ctrl+u ctrl+d half pages, `/` search, `q` back.
- ctrl+b shift+q: checks for unsaved nvim files, working agents and running programs, then restarts herdr through the service. open herdr windows close, `herdr` reopens them.
- full stop, rare, no checks: `systemctl --user stop herdr-server`. the next `herdr` then starts its own server. from the phone: `systemctl --user start herdr-server`, a second, then `herdr`.

## what the repo does

- `modules/network.nix`: sshd takes keys only, user eric only, no passwords, no keyboard interactive.
- `hosts/desktop/configuration.nix`: the phone's public key, limited to the phone's tailnet addresses (`from=`), no forwarding of any kind (`restrict,pty`).
- `home/login-watch.nix`: notification on every remote login. stays on screen until the session ends, then turns into "remote session ended" with the times, kept in the notification list.
- `home/herdr.nix`: the `herdr-server` user service, the restart popup behind ctrl+b shift+q (`configs/herdr/quit.sh`).
- tailscale itself: `modules/optional/work.nix`.

## checking who was in

- notifications: one entry per login in ashell's list.
- `journalctl -u sshd`: every login with time, tailnet address and key fingerprint, also refused attempts.
- `last`: login history.
- `loginctl list-sessions`: open sessions right now, ssh ones have a `pts/` tty.
- tailscale admin console: when the phone was last online.

herdr has no list of attached clients, nothing to see there.

## tailscale policy

lives in the admin console (access controls), not in nix. copy of the live one below, keep both the same.
phone reaches ssh on the desktop and nothing else, the desktop reaches everything. no ssh section, so tailscale ssh stays off.
tailscale warns against tags on phones, so devices go by address. addresses from `tailscale status --json`.
an alias holds one address, so ipv4 and ipv6 each get one. the `desktop` name can resolve to either.

```hujson
{
  "hosts": {
    "desktop": "100.72.125.39",
    "desktop-v6": "fd7a:115c:a1e0::4801:7df6",
    "phone": "100.113.174.124",
    "phone-v6": "fd7a:115c:a1e0::fb36:ae7d",
  },
  "grants": [
    // desktop to every device, e.g. the jupyter cluster
    {"src": ["desktop", "desktop-v6"], "dst": ["*"], "ip": ["*"]},
    // phone (iphone-14-pro) to ssh on the desktop only
    {"src": ["phone", "phone-v6"], "dst": ["desktop", "desktop-v6"], "ip": ["tcp:22"]},
  ],
  "tests": [
    {"src": "phone", "proto": "tcp", "accept": ["desktop:22"], "deny": ["desktop:22000", "desktop:8384"]},
  ],
}
```

surface on the tailnet later: add it to hosts and a grant like the desktop's.

## firewall

the nixos firewall doesn't filter tailnet traffic. tailscale's own chain runs first in INPUT and accepts everything on tailscale0 (checked 2026-11-29):

```
-A INPUT -j ts-input
-A INPUT -j nixos-fw
-A ts-input -i tailscale0 -j ACCEPT
```

so the tailscale policy above is the only network filter on the tailnet, and narrowing `networking.firewall` on tailscale0 changes nothing. `trustedInterfaces` in `work.nix` has no effect for the same reason.
a local filter on top would need tailscale's `--netfilter-mode=nodivert`, skipped while ssh needs the phone key anyway.
udp 41641 is open on every interface, that's tailscale's wireguard port, it ignores packets that aren't from tailnet devices.

## phone setup

1. tailscale app, same github login as the desktop. the tailnet is `erickrevalis.github`, tailscale has no accounts of its own, a github tailnet can't move to another login later.
2. webssh: settings, ssh keys, +, generate, ed25519. copy the public key, the one line starting with `ssh-ed25519`. never the private key.
3. public key to the desktop: share sheet, tailscale, desktop. on the desktop `sudo tailscale file get ~/Downloads`.
4. admin console: save the old policy somewhere first, paste the one above, the tests run on save. before the key, the policy is the only tailnet filter.
5. key into `hosts/desktop/configuration.nix`, `nrs`.
6. webssh: new ssh connection, host `100.72.125.39` (not `desktop`, webssh's own name lookup doesn't know tailnet names), user `eric`, the phone key. connect, `herdr`.
7. first connect asks to trust the desktop. webssh shows the md5 form, ed25519 `f5:52:ed:89:dc:bd:19:8b:cd:d2:c8:0a:02:3f:9a:29` (sha256 `tJkKJPvAvZqfHjQ5C3IuKRVgWmdUA7GjgACaehvADYs`). check with `ssh-keygen -l -E md5 -f /etc/ssh/ssh_host_ed25519_key.pub`.

sshd logs a warning on every webssh login: no post quantum key exchange, webssh offers only curve25519-sha256. still secure today, check again when webssh adds mlkem768x25519.

phone lost: remove the device in the admin console and the key from the repo, `nrs`.

## later

- mosh, only if dropped connections get annoying. needs `mosh-server` and udp 60000 to 61000 on tailscale0.
