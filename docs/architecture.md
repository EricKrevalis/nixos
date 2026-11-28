# architecture

## the flake

`flake.nix` holds a `common` attrset every host shares: username, timezone, locale, git config, toggles.
`mkHost` next to it builds a nixos system from `common` merged with the host's overrides.

the merged result is `settings`, passed to every module through `specialArgs`.
so any module can read `settings.username`, `settings.nvidia` and so on without importing anything.

## no layers

the old base/polish/dev layers are gone.
the system is built to work as one piece, so it ships as one piece: everything shared is always on.
only what really splits off cleanly is a toggle: hardware (`nvidia`, `laptop`) and machine roles (`gaming`, `work`, `arkenfox`, `llm`, `recording`).

the toggles live in `flake.nix` per host.
role toggles are always listed, unused ones at false.
hardware toggles only show up on hosts with that hardware, the desktop has no `laptop` line:

```nix
desktop = mkHost (common // {
  hostname  = "desktop";
  gaming    = true;
  work      = true;
  nvidia    = true;
  arkenfox  = true;
  llm       = false;
  recording = false;
});
```

each optional module gates itself with `lib.mkIf settings.<toggle>`, system and home side alike.
a misspelled toggle is a missing attribute, so it fails at eval, never silently.

## module layout

```
modules/            system side, one file per domain
  default.nix       entry, imports everything
  boot/network/locale/session/audio/storage/fonts/stylix/packages/users/nix .nix
  optional/         gaming.nix, nvidia.nix, work.nix, laptop.nix, llm.nix, recording.nix, guarded by their toggle
home/               home manager side, one file per program
  default.nix       entry, imports everything
  theme/shell/ssh/git/ghostty/fuzzel/niri/ashell/... .nix
  optional/         gaming.nix, arkenfox.nix, guarded by their toggle
```

the unit rule: home splits per program. one file answers "how is X configured".
modules split per domain. system options rarely belong to one program, they only make sense together.
the session launch is the example, it spans getty, niri, pam and portals in `session.nix`.

host specific config (hardware, drive mounts, monitor layout) lives under `hosts/<host>/`, not in the modules.
the modules stay portable across machines.

## home manager

home manager runs as a nixos module so it rebuilds with the system. each host gets:

- `home/`, the shared user config, every program its own file.
- `hosts/<host>/home.nix`, per-host overrides: monitor layout, device specific bits.

## the template

`templates.default` points at the whole repo, so the fork starter and what actually runs are the same files, nothing to keep in sync:

```bash
nix flake init -t github:EricKrevalis/nixos
```

a fork copies everything, deletes `hosts/desktop` and `hosts/surface`, and starts from the commented `nixos` host entry with the empty `hosts/nixos` host.
