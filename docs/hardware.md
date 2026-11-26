# hardware optimizations

what's tuned for performance or hardware health, where it lives, why, and which machine it applies to.
most of it is shared, a few bits are desktop or surface only.

## cpu

- **microcode** (every host): loaded at boot, amd on the desktop's 5950X (version 0xa201030), intel on the surface. on by default, nothing set in the repo.
- **governor** (desktop): `powersave` on the `amd-pstate-epp` driver, epp hint `balance_performance`.
  that's the modern amd-pstate path, not the old laggy powersave, it still boosts to full clocks on demand.
  left at the default, forcing `performance` only adds idle heat. gamemode switches to `performance` per game anyway.

## memory

- **swap**: none on disk, on either host. no hibernate, disk swap would only wear the nvme for little gain (32 GiB desktop, 16 GB surface).

## storage

- **fstrim** (every host): weekly `fstrim.timer`, on by default in current nixos (`services.fstrim.enable`), nothing set in the repo. keeps trim current on the ssd.
- **io scheduler** (desktop): all three nvme drives run `[none]`, the kernel default and the right one for nvme. nothing to set.
- **root fs** (every host): ext4, `relatime`. relatime already skips almost all access time writes, noatime would save next to nothing, skipped.

## gaming sysctls (gaming toggle)

- **vm.max_map_count** = 2147483642 (`modules/optional/gaming.nix`): some proton games crash on the default limit, this is the steamos/fedora value.

## gpu (desktop)

nvidia tuning lives in `modules/optional/nvidia.nix`.
it's on the latest branch right now, swapped in to test the firefox flicker (latest has dmabuf mmap on discrete gpus since 610, the code path the flicker sits on).
stable sits right below it as a commented fallback, roll back at the boot menu if latest regresses.

## surface

- **kernel**: linux-surface, patched by the nixos-hardware `microsoft-surface-pro-intel` profile, longterm branch. no cache has it, it compiles locally, about 2h. details in the builds section of `docs/todo.md`.
- **touch, pen, performance profiles**: on by default from that same profile, nothing set in the repo. the waybar battery pill opens a menu to switch profiles.

## evaluated and skipped

- **zen kernel**: not an upgrade in most cases now, the desktop stays on the default lts.
- **mitigations=off**: real cpu gain, not worth the security tradeoff on a daily machine.
- **systemd-oomd / earlyoom**: kill processes under memory pressure. not needed with this much ram and no swap, the kernel's own oom killer covers the rare runaway.
- **transparent hugepages tuning**: the default `madvise` is already right, nothing to do.
- **fwupd**: flashes device firmware (bios, ssd, peripherals) from lvfs. off by default, switched on only for a firmware check, steps in `docs/maintenance.md`.
