# secrets

sops-nix is wired in (the module, plus the host key path in `modules/nix.nix`), nothing else exists yet: no `.sops.yaml`, no `secrets/` dir, no secrets.
the monitor layout, serials and audio tweaks sit in the repo as plaintext by choice, none of it is credential-like.
this file is the plan for when a real secret shows up: how it gets encrypted, decrypted and used.

## how decryption works

`.sops.yaml` will list who can decrypt anything under `secrets/`, two recipients:

- my personal age key, private half in `~/.config/sops/age/keys.txt`, backed up off the machine.
  it edits and recovers secrets from anywhere and survives a machine dying.
- the host's age key, derived from its ssh host key (`/etc/ssh/ssh_host_ed25519_key`).
  it decrypts on its own at activation, nobody has to type anything.

every secret gets encrypted to both, so the host opens them at boot and i can open them by hand later.
the public halves are safe to commit. only the private halves matter, they never go in the repo.

## the pattern

sops decrypts at activation, not while nix evaluates. a secret can't end up inside a file nix generates.
each secret is a plain config fragment instead, decrypted to a path the program reads itself at runtime.
the fragment sits under a single `conf` key, pulled out with `key = "conf"`.

what a secret would look like, using a private git identity as the example:

| secret | holds | decrypts to | pulled in by |
|--------|-------|-------------|--------------|
| `ssh-work` | a private git identity | `/run/secrets/ssh-work` | ssh `Include` |

the wiring goes in the host: a `sops.secrets` block in `hosts/<host>/configuration.nix`, the include on the consumer side in `hosts/<host>/home.nix`.

## editing a secret

```bash
nix-shell -p sops --run 'sops secrets/<file>.yaml'
```

sops opens the decrypted file in `$EDITOR`, re-encrypts on save.
needs the personal key at `~/.config/sops/age/keys.txt`.
the next rebuild picks up the change.

## adding a new machine

1. rebuild so openssh generates the host key.
2. get its age public key:
   ```bash
   nix-shell -p ssh-to-age --run 'ssh-to-age < /etc/ssh/ssh_host_ed25519_key.pub'
   ```
3. add it to `.sops.yaml` under `keys` with a `&hostname` anchor and reference it in the `creation_rules` age list.
4. re-encrypt so the new host becomes a recipient, run from a machine that can already decrypt:
   ```bash
   nix-shell -p sops --run 'for f in secrets/*.yaml; do sops updatekeys "$f"; done'
   ```

## the personal key

generated once, not tied to any machine:

```bash
mkdir -p ~/.config/sops/age
nix-shell -p age --run 'age-keygen -o ~/.config/sops/age/keys.txt'
```

back up `keys.txt` to the work drive and a password manager.
it's the only way to recover every secret if a machine is lost, the repo never holds it.

## ssh user keys

public identities are declarative in `flake.nix` common as `sshIdentities`, a map of git host to key filename.
`home/ssh.nix` renders an ssh config block per entry, each with `IdentitiesOnly yes` so the agent never offers the wrong key.
adding a public service is one line:

```nix
sshIdentities = {
  "github.com" = "id_ed25519_github";
};
```

private identities never go in `common`, the repo is public.
one would live in a secret like `ssh-work` above, pulled into `~/.ssh/config` via `programs.ssh.includes`.

keys themselves are never in the repo, regenerate per machine:

```bash
ssh-keygen -t ed25519 -C "Eric Krevalis <eric.krevalis@gmail.com>" -f ~/.ssh/id_ed25519_github
```

upload the `.pub` to the service, then test with `ssh -T`.
