# first build and recovery

what the flake doesn't handle itself: pointing `nixos-rebuild` at this repo on a fresh install, and getting back to a working system when a build breaks.

## how my system finds this repo

the repo lives at `~/.config/nixos`, set as `repoPath` in the `common` block of `flake.nix`.
a clone anywhere else changes that one line. the niri config include, the nvim config link, `nrs` / `nrb` and `initDev` all read it.
i reference it explicitly when i rebuild, no `/etc/nixos` symlink.
the `nrs` / `nrb` aliases (from `home/shell.nix`) run nh (`modules/nix.nix`), which wraps nixos-rebuild:

```bash
nh os switch ~/.config/nixos
nh os boot   ~/.config/nixos
```

nh builds as my user, asks for sudo only to activate, shows a progress tree and a package diff after the switch.
without nh (a fresh install), the same thing is `nixos-rebuild switch --elevate sudo --flake ~/.config/nixos`.
sudo as a flag, not in front: it builds as me and only activates as root. `sudo nixos-rebuild` would evaluate my repo as root, which nix can refuse for a repo root doesn't own.

with no `#attr` on the flake, both build the config matching the hostname.
`desktop` builds `nixosConfigurations.desktop`, `surface` builds its own.

explicit on purpose.
the old setup symlinked `/etc/nixos/flake.nix` to the repo, a bare `nixos-rebuild switch` worked that way.
only because nixos-rebuild follows the symlink itself. plain `nix` commands against `/etc/nixos` broke on it.
an explicit `--flake` path works everywhere. the aliases keep it short.
the catch: a bare `nixos-rebuild switch` finds nothing now. always `nrs` / `nrb` or the full command.

## redoing this on a fresh machine

1. install nixos from the iso, get online.
   hardware the stock iso can't drive (the surface's wifi) needs a custom iso first, see `docs/iso.md`.
2. `nix-shell -p git`, then clone the repo to `~/.config/nixos`. another folder works too, set `repoPath` in `flake.nix` to match.
3. generate the hardware config for that machine:
   ```bash
   sudo nixos-generate-config --show-hardware-config > ~/.config/nixos/hosts/<host>/hardware-configuration.nix
   ```
4. make sure the machine has a `mkHost` entry in `flake.nix`.
   the hostname comes from that entry (`modules/network.nix` reads it). a fresh install is still called `nixos` until the first build.
5. first build, host spelled out. neither the alias nor the hostname exists yet:
   ```bash
   nixos-rebuild switch --elevate sudo --flake ~/.config/nixos#<host>
   ```
   an older iso's nixos-rebuild spells the flag `--sudo`.
6. reboot. after that `nrs` / `nrb` work from any new shell.

no secrets are defined right now, so a fresh machine comes up complete.
once some exist: restore my personal key to `~/.config/sops/age/keys.txt`, add the new host as a recipient (both in `docs/secrets.md`), then rebuild.

## if a rebuild breaks things

every switch saves a new generation. going back always works.

- at the boot menu, pick an older generation that works.
- from a shell: `nixos-rebuild switch --rollback --elevate sudo`.
- list generations: `nixos-rebuild list-generations`.
