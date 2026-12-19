# maintenance

## checks after a rebuild

after any `nrs` or `nrb`:

- niri started, ashell visible with clock and tray on every monitor
- `Mod+Enter` opens ghostty
- `Mod+t` opens fuzzel
- audio: ashell's audio menu shows both devices, playback works
- neovim: open a .nix file, LSP attaches (`:LspInfo`), blink popup appears
- firefox opens, arkenfox active (`about:config`, search `arkenfox`)
- bluetooth connects to the speaker
- screenshot: `Shift+Print`, select a region, satty opens
- cliphist: `Mod+c` shows history
- goxlr-utility daemon running (desktop), its icon in the tray: `systemctl --user status 'app-goxlr\x2ddaemon@autostart'`
- gaming when relevant: steam opens, gamemode active under a game

## updating

five inputs in the flake: nixpkgs, home-manager, sops-nix, stylix, nixos-hardware.
the other four follow nixpkgs, everything builds against the same one.

update all inputs:

```
cd ~/.config/nixos
nix flake update
nrs
```

update one input:

```
nix flake update nixpkgs
```

watch after an update:

- nvidia driver: `nvidiaPackages.latest` follows the latest branch on its own.
  stable is commented as a fallback right below the latest line in `modules/optional/nvidia.nix`.
  check that file if niri breaks or the driver stops loading.
- desktop kernel: on LTS. a kernel bump can clash with the nvidia open modules.
  if niri fails to start, check `journalctl -b` before blaming the driver.
- surface kernel: linux-surface from nixos-hardware, no cache has it.
  when an update changes it, nrs compiles for about 2h, plugged in is best.
  `nixos-rebuild dry-build --flake ~/.config/nixos` lists what would compile before committing to it.
- home-manager: follows nixpkgs, always matches. a major release can rename options.
  scan `nrs` output for deprecation warnings.
- stylix: themes from the `gruvbox-material-dark-medium` bundle, an update can change how a themed app looks.
  `docs/colors.md` has what's live, what stays off stylix, and the old forest palette.
- local patches: two in `modules/patches/`, each added with `overrideAttrs`.
  once upstream ships the same change, the patch fails to apply and `nrs` stops with a build error on that package.
  - `wlogout-hjkl.patch` (`home/wlogout.nix`): the power menu's keyboard handling and equal button widths (`gtk_grid_set_column_homogeneous`), own change, no upstream version.
    keep it, redo it against the new source if a wlogout update breaks it.
  - `ashell-niri-workspaces.patch` (`home/ashell.nix`), written for ashell 0.12.1 (2026-11-27), three parts:
    - app icons keyed by workspace id instead of the position on the monitor (the first three hunks in niri.rs).
      upstream fixed this on main after 0.12.1, the first release with it makes these hunks fail. delete them then.
    - hiding niri's trailing empty workspace (the last niri.rs hunk): own change, not upstream.
      keep it, redo it against the new `src/services/compositor/niri.rs` if it stops applying.
    - pill style by focus instead of windows (2026-11-28, own change, keep it): focused workspace full color, shown on another
      monitor ashell's dim shade, the rest a plain ring, app icons mark the ones with windows. one line in `src/modules/workspaces.rs`.
    - `nrs` warns as soon as ashell is no longer 0.12.1. check ashell's changelog, update the patch, then set `patchedFor` in `home/ashell.nix` to the new version.

sops-nix updates freely, no secrets defined.

after any update run the checks above.

## updates outside the flake

these are not pulled by `nix flake update`.

- neovim plugins: `:Lazy update` inside nvim, writes `configs/nvim/lazy-lock.json`, a repo change to commit.
- ublock filter lists: manual refresh from the ublock dashboard, not declarative.
- firmware: `services.fwupd.enable` is false in `modules/storage.nix`.
  flip on, `nrs`, `fwupdmgr refresh && fwupdmgr update`, then flip off. the flash persists on the device.
- arkenfox `user.js`: `cd configs/firefox && ./updater.sh -n -d`, then review `git diff user.js` before `nrs`.
  always with `-n`. without it the updater merges the overrides into `user.js`, nix then appends them a second time.
  details in `docs/firefox.md`.

## ssd health

smartd (`modules/storage.nix`) watches every drive: new errors or a lower spare go to the journal and a wall message.
long self-test on the 1st of each month at 03:00, a missed one runs after the next boot.
warnings not cleared yet pop up in red a minute after login and every full hour (`home/disk-health.nix`).
a click on the popup opens them with a clear prompt, no is the default. `disk-health` shows the same prompt by hand.

```
journalctl -u smartd
sudo nix shell nixpkgs#smartmontools -c smartctl -x /dev/nvme0
```

## don't

- no imperative upgrades: `nix-env -u`, `nix-channel --update`. they break the declarative model, the flake ignores channels.
- don't hand-pin the nvidia driver. `nvidiaPackages.latest` already tracks the branch through the flake update.
- don't bump `stateVersion`. it is a compatibility marker, not a version to keep current.

## clearing old generations and garbage

nix gc runs weekly, 30-day retention, set in `modules/nix.nix`. nh's own clean stays off so the two don't overlap.
to run it now, nh is the easy way. keeps at least 5 generations plus everything from the last 7 days, shows the list and asks first:

```
nh clean all --keep 5 --keep-since 7d --ask
```

it also clears old gc roots (stray `result` links, `.direnv` caches), `--keep-one` keeps one per direnv project. `--dry` only prints.
no sudo in front, nh asks for it itself.

the plain nix commands, to go further:

delete all old system generations and collect garbage:

```
sudo nix-collect-garbage -d
```

delete generations older than N days instead of all:

```
sudo nix-collect-garbage --delete-older-than 30d
```

it keeps the generation that was active N days ago, so the state from back then stays reachable.
to drop one specific generation, delete it by number, then collect.
never the one the machine booted from until a newer one has booted fine, it's the proven fallback. `/run/booted-system` keeps its paths alive until the next reboot anyway.

```
sudo nix-env -p /nix/var/nix/profiles/system --delete-generations <n>
sudo nix-collect-garbage
```

the boot menu shows only the 10 newest generations. an older one that still exists, switched to by number:

```
sudo nix-env -p /nix/var/nix/profiles/system --switch-generation <n>
sudo /nix/var/nix/profiles/system/bin/switch-to-configuration boot
```

`boot` makes it the default at the next start, `switch` instead activates it right away.

home-manager runs as a nixos module, its generations ride along with the system ones. the sweep above covers them.
there's no `home-manager` command installed, nothing separate to clean.

store size before and after:

```
du -sh /nix/store
```

`nix store gc` collects garbage without touching generations.
`nix-collect-garbage -d` removes generations first, then collects.
do the generation sweep first to actually free space.

## leftovers nix doesn't clean

nix gc only cleans `/nix/store`.
anything a program writes while running stays behind when it leaves the config or its toggle goes off.
none of it gets deleted on its own. toggled off doesn't mean unwanted, steam off still keeps the games for later.
the commands below only look, none of them delete anything.

| where | what piles up |
|-------|---------------|
| `/var/lib/<service>`, `/var/lib/private/<service>` | service data. services running as a throwaway user (ollama) keep theirs under `private/` |
| `~/.config`, `~/.local/share`, `~/.local/state`, `~/.cache` | settings, data and caches of apps no longer in the config |
| gc roots | links that keep old store paths alive, gc skips them: channels, `.direnv` dirs in projects, stray `result` links |
| home-manager backups | `*.backup` files, left when home-manager replaced a file that was already there. some games name their saves `.backup` too, check the path first |
| steam | proton prefixes (a windows folder per game, saves can live there) and shader caches of uninstalled games, in `~/.local/share/Steam/steamapps` and any extra library folder |
| podman | images, containers, volumes |
| `/boot` | boot entries of the 10 newest generations only (configurationLimit in `modules/boot.nix`), older entries go on the next rebuild |
| journal | systemd logs |

```
sudo du -sh /var/lib/* /var/lib/private/* 2>/dev/null | sort -rh | head
du -sh ~/.config/* ~/.local/share/* ~/.local/state/* ~/.cache/* 2>/dev/null | sort -rh | head -25
nix-store --gc --print-roots | grep -v -e '^/proc' -e '/run/'
find ~/.config ~/.local -name '*.backup'
du -sh ~/.local/share/Steam/steamapps/{compatdata,shadercache}/* 2>/dev/null | sort -rh | head
podman system df
df -h /boot
journalctl --disk-usage
```

a `compatdata/<id>` with no matching `steamapps/appmanifest_<id>.acf` is from an uninstalled game.
it can hold the only copy of the saves if the game has no steam cloud, check before deleting.

### known leftovers

last checked on the surface, 2026-11-26.
keep: wanted again once its toggle comes back.
stale: nothing in the config uses it anymore.
clutter: home-manager puts it back on every switch, harmless.
anything here gets deleted by hand only, if at all.

| path | from | status |
|------|------|--------|
| `/var/lib/private/ollama` | downloaded ollama models, `llm` off since 2026-11-26 | keep |
| `/nix/var/nix/profiles/per-user/root/channels`, `channels-1-link` next to it, `~/.nix-defexpr` | the channel the installer set up, nixpkgs from 2026-07-05, holds 199 MB in the store | stale. channels off in `modules/nix.nix` since 2026-11-26, the option never deletes the links. `~/.nix-defexpr` trashed 2026-11-28. links removed on desktop and surface 2026-11-29, gc freed the space. on a new install: `sudo rm /nix/var/nix/profiles/per-user/root/channels /nix/var/nix/profiles/per-user/root/channels-1-link` |
| `~/.config/google-chrome`, `~/.cache/google-chrome` | chrome, never in the config | stale, 61 MB |
| `~/.config/mozilla/firefox/arkenfox-tinkered/search.json.mozlz4.backup` | home-manager's copy of the old firefox search settings | stale |
| `~/.mozilla` | old firefox dir, the profile moved to `~/.config/mozilla` | stale, 12 KB |
| `~/.config/blender`, `~/.config/forge`, `~/.config/gdu` | stylix themes for apps that aren't installed | targets off in `home/theme.nix` since 2026-11-26, home-manager drops the files on the next switch, empty dirs may stay |

big but in use, not leftovers: steam 45 GB, teams-for-linux 655 MB (electron keeps its cache in the config dir), firefox-previews 125 MB (the firefox profile the nvim and jupyter previews open in).

## working on the config

`docs/todo.md` is the source of truth, pick a task from there.
research it, implement it through nix. the repo stays the live config.

for a change:

1. edit the file in `~/.config/nixos`
2. `nrs` to apply
3. test
4. commit once it works
