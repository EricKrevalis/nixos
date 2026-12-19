# modules

what each file holds and where new things go.
`modules/default.nix` and `home/default.nix` are the tables of contents, this is the prose version.

## modules/ (system side, one file per domain, all always on)

- `boot.nix`: systemd-boot.
- `network.nix`: hostname, NetworkManager, openssh (keys only, user eric only, closed on the lan, reachable over tailscale). phone access in `docs/phone.md`.
- `locale.nix`: timezone plus the en_US/en_DK/en_IE locale split.
- `session.nix`: the session. tty autologin, niri launch via `loginShellInit` (`niri-session`), the niri module (its portals: gnome for screen capture, gtk for the rest), xwayland-satellite, hardware.graphics, soteria polkit agent, swaylock pam, speech-dispatcher off, `NIXOS_SPEECH=False` so vesktop doesn't try it. also declares the launch hook (`host.sessionPreExec`) the nvidia module fills.
- `audio.nix`: pipewire stack, bluetooth.
- `storage.nix`: thunar plus volman and archive plugins, gvfs, tumbler, udisks2, smartd (monthly long self-test), fwupd toggle (off).
- `fonts.nix`: the explicit font set, default packages off.
- `stylix.nix`: system-wide theming from the gruvbox-material-dark-medium bundle, pinned fonts. keeps the scheme package out of gc.
- `packages.nix`: system packages (core cli, desktop tooling, global toolchains) and the nixpkgs config.
- `users.nix`: the user account, zsh system wide so it works as the login shell.
- `nix.nix`: flakes, store optimization, the nix-community cache, weekly gc, channels off, nh (behind nrs/nrb, its own clean off), sops-nix age key config.

## modules/optional/ (toggled)

- `gaming.nix` (`gaming`): steam + GE-Proton, gamescope, gamemode, vesktop, 32-bit GL, vm.max_map_count bump.
- `nvidia.nix` (`nvidia`): proprietary driver, modesetting, open kernel modules, the gbm/glx env vars fed through the launch hook, the vram profile that stops niri pooling freed memory.
- `work.nix` (`work`): eduvpn client, teams, the vpn network tweaks, tailscale (jupyter clusters, the phone's ssh, see `docs/phone.md`).
- `laptop.nix` (`laptop`): brightnessctl for backlight control, upower for the battery in ashell.
- `llm.nix` (`llm`): ollama. nvidia hosts get the gpu server plus the cuda cache, everything else only the client, for a server on another machine.
- `recording.nix` (`recording`): obs studio, virtual camera off.

## home/ (one file per program, all always on)

each file is named for the program it configures, so the answer to "how is X set up" is `home/X.nix`.
the exceptions that bundle a bit more:

- `theme.nix`: gtk dark, icon theme, cursor.
- `shell.nix`: zsh, starship, zoxide, fzf, direnv.
- `mime.nix`: default apps plus the iso-mount helper.
- `niri.nix`: generates `~/.config/niri/config.kdl`. includes the hand-written `configs/niri/config.kdl`, adds the named workspaces, stylix border colors, cursor, startup programs, then the host's `host.niriConfig`. declares `host.persistentWorkspaces`, the workspace map a host fills in its `home.nix` next to the monitor layout.
- `ashell.nix`: the bar and notification daemon, patched (`modules/patches/ashell-niri-workspaces.patch`, see `docs/maintenance.md`). config built from `configs/ashell/config.toml` plus the stylix colors (ashell has no include), changes need nrs. workspace pills base0A on every monitor, background base00 at 60% brightness so the bar sits darker than the windows.
- `login-watch.nix`: a notification for every remote login, from logind's session signals.
- `disk-health.nix`: red popup for smartd warnings not cleared yet, a minute after login and every full hour. a click opens them with a clear prompt (`disk-health`).
- `nvim.nix`: the editor tooling (grammars, lsp servers, formatters), the lua config is an out-of-store symlink to `configs/nvim`.

## home/optional/ (toggled)

- `gaming.nix` (`gaming`): mangohud. the steam fullscreen rule is a window rule in `configs/niri/config.kdl`.
- `arkenfox.nix` (`arkenfox`): the hardened firefox profile, user.js, ublock, theme.
- `laptop.nix` (`laptop`): brightness keys as niri binds through `host.niriConfig`, the performance profile menu with its launcher entry.

## where new things go

| what | where |
|------|-------|
| a system domain setting | the matching `modules/<domain>.nix` |
| a new program's user config | a new `home/<program>.nix`, imported in `home/default.nix` |
| gaming | `modules/optional/gaming.nix` or `home/optional/gaming.nix` |
| gpu specific | `modules/optional/nvidia.nix` or a new hardware module |
| laptop specific | `modules/optional/laptop.nix` or `home/optional/laptop.nix` |
| one machine only | `hosts/<host>/configuration.nix` or `hosts/<host>/home.nix` |
| new toggle | a boolean in `flake.nix` common and the starter host, a role toggle in every host block, a hardware toggle only on hosts with the hardware, `lib.mkIf settings.<toggle>` in the module |
