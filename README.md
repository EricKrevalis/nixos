# nixos

my nixos setup for `desktop` and the `surface` laptop.
flake based, home manager runs as a nixos module.
one settings block per host, the rest is shared modules.

## rebuilding

```bash
nrs   # nh os switch ~/.config/nixos, nixos-rebuild switch with a progress tree and a package diff
nrb   # same but boot, applies on next reboot
```

the repo lives at `~/.config/nixos` (`repoPath` in `flake.nix`, change it for a clone elsewhere) and i reference it explicitly, no `/etc/nixos` symlink.
the aliases are defined in `home/shell.nix`.
with no `#attr` on the flake, nh picks the config matching my hostname. plain `nixos-rebuild switch --elevate sudo --flake <path>` still works, a fresh install has no nh yet.
see `docs/bootstrap.md` for the first build on a fresh install (where the aliases do not exist yet).

## how it fits together

every host is one call to `mkHost` in `flake.nix`.
it takes a `settings` attrset (`common` merged with per-host overrides) and threads it into every module.
so everything a machine changes is in that one block:

```nix
desktop = mkHost (common // {
  hostname = "desktop";
  nvidia   = true;   # proprietary nvidia stack
  gaming   = true;   # steam, gamescope, gamemode, vesktop
  work     = true;   # eduvpn, teams
  arkenfox = true;   # hardened firefox profile
});
```

each optional module gates itself on its boolean, a misspelled name fails at eval instead of being silently ignored.
everything else is always on: this system is built to work as one piece, so it ships as one piece.
only the parts that really split off cleanly are toggles: hardware (`nvidia`, `laptop`) and machine roles (`gaming`, `work`, `arkenfox`, `llm`, `recording`).

## layout

```
flake.nix / flake.lock   inputs, the common settings block, one mkHost per machine
modules/                 system side, one file per domain, default.nix imports them all
  optional/              the toggled modules: gaming, nvidia, work, laptop, llm, recording
home/                    home manager side, one file per program, default.nix imports them all
  optional/              the toggled modules: gaming, arkenfox
configs/                 raw config files wired in from modules/ and home/ (nvim, niri, ashell, firefox)
hosts/nixos/             empty starter host a fork begins from
hosts/<host>/            my machines: hardware-configuration.nix, configuration.nix, home.nix
  configs/               raw configs only that machine uses (goxlr, wireplumber)
docs/                    my own notes, not read by nix
```

finding things: `modules/default.nix` and `home/default.nix` are the tables of contents, every file is named for the domain or program it configures.

## using this on your own machine

start your own config from mine:

```bash
nix flake init -t github:EricKrevalis/nixos
```

that copies this whole repo into an empty dir. then:

1. delete `hosts/desktop` and `hosts/surface`, they describe my hardware
2. edit `flake.nix` `common` with your name, email, timezone
3. uncomment the `nixos` host entry, flip the toggles you want
4. generate your hardware config:
   ```bash
   sudo nixos-generate-config --show-hardware-config > hosts/nixos/hardware-configuration.nix
   ```
5. `nixos-rebuild switch --elevate sudo --flake .#nixos` (an older iso spells the flag `--sudo`)

the build fails until step 4 is done, that is on purpose.
nixos will not build a system with no root filesystem, so you cannot switch into a generation that will not boot.

rebuilding one of my actual machines straight from github, no clone needed:

```bash
nixos-rebuild switch --elevate sudo --flake github:EricKrevalis/nixos#desktop
```

## conventions

anything that changes the system goes through nix, so the file in the repo is the live one.
no hand editing the running copy.

- config files: keep the real file in `configs/`, point at it from the module:
  ```nix
  xdg.configFile."app/config".source = ../configs/app/config;
  ```
- scripts are packaged onto PATH with `writeShellApplication` next to the program they belong to (the power menu lives in `home/wlogout.nix`)
- `docs/` is just notes for me, nothing there affects the build

github actions evaluates the flake on every push (`.github/workflows/check.yml`).
