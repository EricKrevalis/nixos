# hardware optimizations

what's tuned for performance or hardware health, where it lives, why, and which machine it applies to.
most of it is shared, a few bits are desktop or surface only.

## cpu

- **microcode** (every host): loaded at boot, amd on the desktop's 5950X (version 0xa201030), intel on the surface. on by default, nothing set in the repo.
- **governor** (desktop): `powersave` on the `amd-pstate-epp` driver, epp hint `balance_performance`.
  that's the modern amd-pstate path, not the old laggy powersave, it still boosts to full clocks on demand.
  left at the default, forcing `performance` only adds idle heat. gamemode switches to `performance` per game anyway.

## memory

- **swap**: 8 GiB swap file + zswap on both hosts (`modules/memory.nix`, since 2026-11-27). red hat's table: at least 4 GB for 8 to 64 GB of ram, so it fits the 32 GiB desktop and the 16 GB surface. zswap keeps most of it compressed in ram, ssd wear is a non issue on modern drives. no hibernate, that would need swap of at least the ram size (red hat: 1.5x) and a per host size.
- **out of memory**: systemd-oomd on user slices closes an app that stalls on memory 80% of the time for 30 s. earlyoom considered and dropped, it closes on low free memory alone.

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
- **touch, pen, performance profiles**: on by default from that same profile, nothing set in the repo. a launcher entry, "Performance profile", opens a menu to switch profiles.

## evaluated and skipped

- **zen kernel**: not an upgrade in most cases now, the desktop stays on the default lts.
- **mitigations=off**: real cpu gain, not worth the security tradeoff on a daily machine.
- **earlyoom**: closes the biggest process once free memory runs low. skipped for systemd-oomd, see out of memory above.
- **transparent hugepages tuning**: the default `madvise` is already right, nothing to do.
- **fwupd**: flashes device firmware (bios, ssd, peripherals) from lvfs. off by default, switched on only for a firmware check, steps in `docs/maintenance.md`.
