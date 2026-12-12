# todo

the sections below are the real list, each task lives in one with a status:
  [ ] todo   [!] planned   [?] testing   [x] done
TODO and testing at the top just mirror the [!] and [?] items. ideas is the tagged idea pool, done the archive.

refs: https://niri-wm.github.io/niri/ (wiki, important software and nvidia pages)

## TODO:
- [!] the stack rethink comes first, its priority list is "next up" in ~/Projects/stack-plan/stack.md (niri + ashell, ghostty, nvim as an ide, zoxide)
- [!] surface kernel still compiles locally, ~2h whenever it changes. next up a weekly ci job that caches it, details in the builds section.
- [ ] discord (vesktop) screenshare still a bit buggy, wayland screencast portal/pipewire, details in the gaming section.

## testing / work-in-progress:
- [?] stylix live on the gruvbox-material-dark-medium bundle, no overrides. visual pass: ghostty, fuzzel, zathura, gtk apps, fzf, lazygit, swaylock, bat, btop. firefox and mangohud stay off stylix, ashell, the niri borders and nvim read the palette in nix.
- [?] cfgs/keybinds in current stack (py, sh, lua, md / nvim / niri / plugins)
- [?] typst stack (tinymist + typstyle + browser preview)
- [?] jupyter (jupyterlab in a firefox window, default kernel from nix, opened from nvim)
- [?] language toolchains (rust, c/c++, js/ts, python via the jupyter env) + direnv
- [?] dev buildout, editor and toolchains, the full task list in the dev section
- [?] preview fix landed, typst/md open a dedicated firefox instance, :q closes it, verifying in use
- [?] teams screenshares from others blank, gpu forced back on, check in a call, details in the work section
- [?] zed editor, first run checks in the dev section

## base:

- [ ] calculator (own app or fuzzel calc mode)
- [x] powermenu eats shifted keys: gone with the fuzzel menu, the power menu is a patched wlogout now (home/wlogout.nix), no letters act at all.
- [ ] archives dead in thunar, fine in yazi. thunar-archive-plugin looks for the helper under its own store path, xarchiver ships xarchiver.tap under xarchiver's. two packages, two paths, so the plugin finds nothing and the context menu stays empty. needs the tap reachable from one place.

## direction:

bigger questions about the shape of the setup, minimal may have gone too far. research first, this is a rebuild not a package add.
- [ ] launcher: fuzzel is thin. see what a fuller one gives (calc, emoji, file search, window switch) and whether it earns the weight
- [!] pdf and images: tracked in ~/Projects/stack-plan/stack.md next up (pdf viewer with buttons, quick image edits)
- [x] tiling itself: niri replaced sway, smoother and more stable here. sway stack removed 2026-11-28
- [ ] judge the above as one build, not app by app, that's the whole point of asking

## niri + ashell:

tracked in ~/Projects/stack-plan/stack.md, "next up" and the niri trial log.

## polish:

- [ ] office suite (libreoffice), docx/xlsx/odt/pptx, also csv/rtf, no handler now
- [ ] email client, wires mailto + .eml/mbox/.vcard, all unhandled now. thunderbird through proton bridge, bridge needs a keyring (none now)
- [ ] calendar, wires .ics + webcal://, unhandled now
- [ ] image editor (gimp or krita), RAW + .xcf, swayimg only views, no edit
- [ ] password manager: bitwarden (eu region), no browser extension, argon2id kdf. test rbw + fuzzel (rofi-rbw/fuzzel-rbw, type via wtype not clipboard) against the bitwarden desktop app, web vault for managing meanwhile. vaultwarden self-host long-term
- [ ] cliphist skips password copies, the wl-paste watcher in home/niri.nix stores everything to ~/.cache/cliphist/db now
- [ ] torrent client, wires magnet:// + .torrent, unhandled now
- [ ] note taking: notesnook (essential plan for checklists) or standard notes free (plain text), undecided

## specialized:

### dev:
- [?] previews fixed, typst/md open a dedicated firefox instance (own profile under firefox-previews/), opens with the file, :q closes window and server, nothing left running, super+shift+q clean. verifying in use.
- [x] lsp + completion foundation: servers from nixpkgs (no mason), calm manual completion, nix/lua/bash/python/markdown
- [ ] nvim colorscheme off the stylix palette, a base16 colorscheme in lazy reading the generated scheme, not its own theme
- [?] typst: treesitter grammar + tinymist server, typstyle format, typst-preview.nvim live browser preview
- [ ] latex: treesitter grammar + texlab server + vimtex for build and forward/inverse pdf search
- [?] jupyter notebooks: jupyterlab in a firefox window, opened from nvim. molten/sixel dropped, too fragile on foot/nvidia
- [?] per-project dev environments: direnv + nix-direnv wired, learn flake devShells next, lsp servers from the project shell
- [ ] compare devenv vs plain devShells: devenv adds services/presets but its own cli steps outside flakes, reach for it when a project needs services, not by default
- [ ] revisit python lsp: on basedpyright + ruff now, re-evaluate pyrefly (1.0) and ty (still beta) once they harden
- [?] podman: rootless, docker alias via dockerCompat, no docker socket (its group is root-equivalent). compose and gpu passthrough not set up
- [?] language toolchains: rust, c/c++, js/ts global for scratch use, python rides the jupyter env, projects pin their own via devShells
- [ ] research the top employable languages more before adding toolchains, current landscape read: python, js/ts, java, c#, c/c++, go, sql, rust
- [ ] learning track, cover languages worth learning for hire, not just ones already written. settled set: typescript, go, sql on postgres. skip java (known, disliked) and c# for now
- [ ] typescript: tsc global, typescript-language-server + prettier, ts/tsx grammar. formatter choice prettier over biome, verify attrs
- [ ] go: go toolchain global (gofmt and gopls builtin), gopls lsp, goimports format, go grammar
- [ ] sql/postgres: postgres engine (always-on local service vs per-project devShell tbd), sqls lsp over postgres-lsp, sqlfluff format on the postgres dialect, sql grammar
- [?] zed editor in home/zed.nix. vim mode, relative numbers, format on demand, ai left on, telemetry off, stylix theme.
  language servers come from home/nvim.nix through path lookup, npm ones run on the nix node.
  first run: extensions install (nix, lua, toml, typst, marksman, bash is built in now), lsp attaches on nix, rust, python, the ai panel works.
- [ ] ultra lategame: pi harness, ponytail/caveman, maybe open LLM, huge optimizations

### nvim, to explore later:
- [ ] snacks.nvim with image on (part of "nvim as the ide" in ~/Projects/stack-plan/stack.md), needs ghostty or kitty. per feature extras: gs (pdf), tectonic or pdflatex (latex math), mmdc (mermaid), treesitter grammars for images inside docs (latex, typst, html, css)
- [ ] gitsigns: git gutter signs, stage/reset/navigate hunks, inline blame, complements lazygit's commit view
- [ ] mini.surround: add/change/delete the pair around text, manual so not aggressive
- [ ] treesitter-textobjects: function/class/argument motions, source matched from nix like the grammars
- [ ] telescope-ui-select: route lsp pickers like code actions through telescope, not a bare list
- [ ] fidget: lsp progress spinner
- [ ] trouble: project-wide diagnostics panel
- [ ] luasnip + friendly-snippets: snippet library, blink's builtin covers the basics for now
- [ ] render-markdown: in-buffer markdown rendering
- [ ] direnv plugin: nvim opened from thunar, fuzzel or yazi misses the project devShell, gets the system lsp and toolchain instead. load the file's .envrc per buffer, compare plugins first
- [ ] docs/nvim.md: write up the dev setup decisions (treesitter from nix, blink lua matcher, basedpyright + ruff, format on demand)

### gaming:
- [ ] steam rebuilds its shader cache every reboot, re-validates and re-processes vulkan shaders on boot, investigate the cache setup
- [ ] performance pass for the box (cpu, ram, gpu), research what's worth tuning for gaming
- [ ] discord (vesktop) screenshare still a bit buggy, likely a wayland screencast portal/pipewire issue, investigate
- base stack complete (steam + GE-Proton, gamescope, gamemode, vesktop, mangohud), see done

### nvidia:
- [ ] fan/clock control on wayland, nvidia-settings is useless there (needs Xorg), LACT is the lead candidate, research in depth

### work:
- [?] teams: other people's screenshares show nothing.
  teams-for-linux turns the gpu off on native wayland unless set explicitly, webgl goes with it. modules/optional/work.nix writes /etc/teams-for-linux/config.json with performance.disableGpu false.
  test: after nrs and a teams restart, watch someone share in a call. the gpu is on if `pgrep -af "type=gpu-process" | grep -c use-gl=disabled` prints 0.
  still blank: not the gpu, revert and keep digging. whole teams window blank: revert, try the xwayland route (ozone-platform x11 + wayland.xwaylandOptimizations)

## hardware / system:

- [ ] udev rules for the input and audio peripherals
- [ ] usb dac control

## maintenance:

cleanup nix doesn't handle on its own.
- [ ] sweep stray dotdirs and ~/.cache bloat that builds up over time
- [x] cleanup guide written, "leftovers nix doesn't clean" in docs/maintenance.md. commands that only look, plus a list of known leftovers
- [ ] root channel: channels off in modules/nix.nix. after nrs the old links still hold 199 MB, the rm commands are in the known leftovers of docs/maintenance.md
- [x] stylix targets for blender, forge and gdu off in home/theme.nix, none of them installed

## audio:

- [ ] test routing between both devices (mic interface and usb dac)

## home-manager:

- [ ] nvim as the ide: file tree, agent chat, toggled terminal, previews. plan in ~/Projects/stack-plan/stack.md, next up 15
- [ ] remaining ssh work (tunnel/jump hosts, per secrets.md). remote resilience: tmux for session persistence, mosh on top only for flaky/roaming links (needs a udp port open), pair mosh with tmux not zellij.

## secrets:

- [ ] when the first secret lands: create .sops.yaml with the personal key and both host keys (desktop, surface), steps in docs/secrets.md

## builds:

measured on the surface from the nix build logs.
2026-11-18 update: kernel ~258 min and ollama-cuda ~188 min at the same time, 4h+ in total.
kernel alone ~121 min, rebuilt on purpose on 2026-11-26, plugged in on the balanced profile. sharing the cpu with cuda roughly doubled it.
tidal-hifi ~10 min, zotero ~5 min, everything else seconds.
- [!] linux-surface kernel, patched by nixos-hardware, no cache has it, ~2h per compile.
  only recompiles when nixos-hardware moves to a new version or patch set, or a nixpkgs update changes the compiler toolchain.
  the 2026-11-26 update left it alone, the logs show kernel builds on 2026-09-23 and 2026-11-18.
  plan: a weekly github actions job runs the flake update, builds only the kernel (`nixosConfigurations.surface.config.boot.kernelPackages.kernel`), pushes it to a public cachix cache and opens a pr with the new lock.
  merge, pull, nrs downloads the kernel instead of compiling it.
  setup: cachix account, a public cache (the kernel is gpl, nothing unfree goes in), its auth token as the repo secret `CACHIX_AUTH_TOKEN`, then the cache as a substituter on the surface.
  limits: the free runner has 4 cores, 16 GB ram, 14 GB disk (clear space first) and 6h per job. cachix free tier holds 5 GB and drops the least used paths first.
  pin the actions to commit hashes, the job holds the token that decides what the surface installs as root.
- [ ] trim the kernel config, only if the cache plan falls through. a dropped driver can cost touch, pen, wifi or booting at all, and every bump needs rechecking
- [ ] tidal-hifi builds locally, ~10 min. its electron build has an unfree license, cache.nixos.org skips it.
  high-tide is the alternative: native gtk and cached. but an unofficial api, nixpkgs behind upstream at 1.5.0, the login needs a keyring (none set up, tty autologin wouldn't unlock one).
  revisit together with the keyring for the password manager
- [ ] zotero builds locally, ~5 min. its bundled firefox esr is marked insecure, cache.nixos.org skips it. kept
- [ ] `nix build --dry-run` per host before applying an update, shows what would compile
- [x] ollama-cuda compiled on every host, even the surface where cuda has no gpu to run on. now behind the `llm` toggle, off on both. nvidia hosts get the gpu server, the rest only the client, pointed at another machine with `OLLAMA_HOST`
- [x] cuda cache found: cache.nixos-cuda.org and cache.flox.dev both had the exact ollama-cuda build. cache.nixos-cuda.org is wired into llm.nix for nvidia hosts, the first enable needs it passed by hand, command in the comment there
- [x] obs moved out of work into its own `recording` toggle, off on both
- [x] nix-community cache stays, it serves claude-code, steam, unrar and the cuda libs. it never had the surface kernel, the old comment saying so is fixed
- [x] dropped the old `pnpm-10.29.2` insecure exception, nixpkgs is on 10.34.7, nothing needs it
- [x] nixos-hardware follows nixpkgs now, one nixpkgs in the lock instead of two, neither kernel changed

## repo:

- [ ] recheck what the flake update before 2026-09-23 changed, stylix especially. the 2026-09-23 bump cleared the regreet and stdenv.isLinux warnings on its own, so some of it may already be gone. confirm before chasing it.
- [x] surface host: generate hardware config and re-enable in flake.nix
- [x] surface: ipts.enable, surface-control.enable and extraGroups don't exist as options anymore, the surface-pro-intel profile turns on touch, pen and performance profile switching by default now. tested working without sudo, removed the stale commented lines.

## ideas:

not committed. pull one up into a section above when it's worth doing.

### desktop
- [ ] removable drive tray icon/applet, so usb sticks can be ejected safely without a terminal
- [ ] per-app workspace assigns if wanted, `open-on-workspace` window rules in configs/niri/config.kdl. niri has no scratchpad
- [x] window resize/move binds: niri's Mod+R preset widths, Mod+-/= width, Mod+Shift+-/= height, no mode needed
- [ ] thunar thumbnails: ffmpegthumbnailer for video, poppler for pdf
- [ ] gtk + qt theming for one consistent look, mismatched now
- [x] hotplug monitor layouts: niri applies its per-output config on connect, no kanshi
- [x] volume osd: ashell shows a popup on volume change and the % in the bar (configs/ashell/config.toml). brightness osd only matters on the laptop, open until the surface runs niri + ashell
- [x] keybind cheatsheet overlay: niri's Mod+Shift+/ hotkey overlay
- [ ] caps lock remap, pointer accel/scroll settings
- [ ] emoji picker on a keybind
- [x] do-not-disturb toggle for games and calls: ashell's settings menu has one, mutes notifications until toggled back
- [ ] per-monitor wallpapers or rotation
- [ ] font rendering knobs (hinting, subpixel)
- [ ] force or auto dark mode across gtk apps
- [x] night light indicator: gammastep and its 45 MB tray icon replaced by sunsetr with a button in ashell (home/sunsetr.nix), 12 MB in total.
- [ ] cliphist size limit or clear on boot
- [ ] clipboard-only screenshot grab, separate from satty
- [ ] scratch note / quick-capture keybind
- [ ] lighter screen recording (wf-recorder), obs sits behind the `recording` toggle now

### shell + tools
- [ ] eza (ls), dust + duf, sd, yq, glow. tealdeer done 2026-11-28 (home/tealdeer.nix)
- [x] jq, in modules/packages.nix
- [x] yazi tui file manager
- [ ] atuin shell history, decide deliberately
- [x] nh for nicer rebuilds, behind nrs/nrb. nh 4.5 draws the build tree itself, nix-output-monitor not needed
- [ ] nix-tree for closure spelunking. nix-index done 2026-11-28: prebuilt small database, a package hint for unknown commands and `, cmd` (home/nix-index.nix)
- [ ] comma, run any nixpkgs program without installing
- [ ] tmux or zellij
- [ ] git commit signing + a global gitignore

### system
- [x] fstrim for ssd health, on by default in nixos, see docs/hardware.md
- [x] swap and an out of memory guard: 8 GiB swap file + zswap + systemd-oomd on user slices (modules/memory.nix)
- [ ] firewall, confirm what's open
- [ ] systemd-boot configurationLimit so the boot menu stops growing
- [ ] scheduled backups (restic or borg), nothing protected now
- [!] dns, vpn, ssh server: tracked under "later" in ~/Projects/stack-plan/stack.md next up
- [ ] btrfs/zfs snapshots if the filesystem supports it
- [ ] printing + scanning if the need ever comes up
- [ ] monitor color/icc profiles
- [ ] apparmor, tighter polkit rules. secure boot moved to the research list of ~/Projects/stack-plan/stack.md
- [ ] ntp/clock format
- [ ] disable the pc speaker beep
- [ ] hdr, parked, check niri's state before picking it up
- [ ] update flow, compare the options before picking one. seen on 2026-11-26:
  ci: DeterminateSystems/update-flake-lock opens a weekly pr with the new lock. fits next to the planned kernel cachix job, then merge, pull, nrs.
  local: `nh os switch --update` shows the package diff, `nh clean` handles gc. nh is already listed under shell + tools.
  unattended: system.autoUpgrade on the flake, a timer that can commit the lock and reboot. risky unwatched, would start a 2h kernel compile on the surface.
  gui: nixbit (kde tray app, pulls the repo, shows new commits, runs the rebuild), nixos-updater (codeberg, tray, assumes /etc/nixos), nixdatifier (generation timeline and diffs), update checker (hourly notify only, /etc/nixos). none tested on niri yet.
  small one: an ashell custom module that lights up while the weekly update pr is open.

## done:

- [x] lsp root_dir falls back to the file's dir, servers attach on loose files not just git repos
- [x] oil q quits back to the previous buffer
- [x] telescope pickers, oil, window splits/buffers, system clipboard both ways, persistent undo verified
- [x] lsp attaches for lua, nix, bash, markdown (python verified)
- [x] blink completion: passive popup, Ctrl-y accepts, enter stays a newline, self. lists lsp items
- [x] conform <leader>cf formats nix/lua/python/bash (after nrs pulls the formatter binaries)
- [x] lualine statusline appears after restart
- [x] <leader>e diagnostic float, and treesitter folds (zM zR za)
- [x] custom autotiler (configs/autotile) replaces autotiling-rs, splits from live window geometry not just on focus. resize fires no ipc event, self-corrects on next focus/move
- [x] power menu (fuzzel --dmenu, own config), fires lock/suspend/reboot/shutdown from Mod+Shift+e, the waybar button and the fuzzel entry
- [x] foot replaced alacritty: shift+enter newline in claude, popups float, "open terminal here", no middle-click paste, Ctrl+Shift+R scrollback search
- [x] float dialogs via sway's built-in auto-float, no explicit for_window rule needed
- [x] screen lock (swaylock + swayidle), unlocks and locks before sleep
- [x] xdg-user-dirs recreate on build
- [x] nvidia suspend/resume clean with powerManagement on, tested under load
- [x] layer restructure: leaner base, fzf/fd/bat to dev, mullvad/btop/cliphist to polish, steam rule to gaming, nvidia launch quirks to nvidia.nix
- [x] file type handling tested (md, txt, pdf, images, audio, video)
- [x] firefox prefs in-repo, not hand-pasted into the profile
- [x] firefox extensions via profile (uBlock + theme), not enterprise policy
- [x] thunar open-with read-only fixed (mimeapps.list unmanaged, x-zerosize files pinned to nvim)
- [x] copy/paste: Ctrl+C/V in gui apps, Ctrl+Shift+C/V in the terminal; Shift+Enter newline in prompts
- [x] primary/middle-click clipboard retired, both copy and paste
- [x] images in cliphist
- [x] cpu microcode managed (amd, 0xa201030)
- [x] old flatpak + broken firefox state cleaned; profile in ~/.config/mozilla, arkenfox SUCCESS
- [x] pipewire sample rate + allowed rates (44.1k/48k) + resample quality
- [x] wireplumber mic chain (mic interface only) and dac output (usb dac prioritized)
- [x] mic settings versioned in configs
- [x] mic interface utility daemon enabled
- [x] shell stack: starship, zoxide (cd), fzf, autosuggestion, syntax highlighting; delta + lazygit on the dev layer
- [x] gaming stack: steam + GE-Proton, gamescope, gamemode, vesktop, mangohud, vm.max_map_count bump
- [x] nvidia stable + open kernel modules, validated under load (thermals, suspend/resume, explicit-sync)
- [x] hardware cursors retested under fullscreen xwayland, WLR_NO_HARDWARE_CURSORS stays removed
- [x] file sync: syncthing user service (home/syncthing.nix), devices and folders set in its gui
