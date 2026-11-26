# firefox

my firefox is arkenfox-hardened and fully declarative.
home-manager owns it, the profile gets rebuilt from the repo every time. wipe ~/.config/mozilla, run `nrs`, it comes back exactly the same.
nothing in the repo is sensitive, it's prefs and uBlock filter settings.
passwords and cookies never lived here. a public repo is fine.

how it splits: firefox is installed on every host and is the default browser, set in home/firefox.nix.
no enterprise policy anywhere, that file is just firefox.enable, so firefox never says "managed by your organization".
the arkenfox hardening sits in home/optional/arkenfox.nix behind the `arkenfox` toggle, off by default. a fork gets a plain firefox unless it flips the toggle.
mullvad-browser is still installed as a second hardened browser, just not the default anymore.

## where the bits live

- `configs/firefox/user.js`, the arkenfox base, straight from their repo. never edited by hand, `updater.sh -n` refreshes it (see bumping arkenfox below).
- `configs/firefox/user-overrides.js`, my prefs on top (quad9 dns, forcing gpu compositing, killing urlbar suggestions, ai off, clear-on-close). this is the file i actually edit for prefs.
- `configs/firefox/updater.sh`, arkenfox's own updater, a copy kept here. only used to bump user.js.
- `configs/firefox/ublock-adminsettings.json`, my uBlock config, exported from the dashboard.
- `configs/firefox/natural_forest_green-1.0.xpi`, the theme.
  a copy lives in the repo, it's an obscure addon that could vanish from amo.
  uBlock gets no copy, it's huge and not going anywhere. pulled by hash instead.
  both go into the profile as the untouched signed xpi from amo. a profile install checks signatures, no repacking.
- `home/optional/arkenfox.nix`, where it's all wired up: the `programs.firefox` block with the profile, the prefs nix manages, and uBlock plus the theme dropped into the profile via `extensions.packages`.
  firefox's own enable and the default browser setting live in `home/firefox.nix`, every host gets those.
- `configs/firefox/README.md`, the by-hand setup guide for a non-nix box, see handing it to a friend below. it sits with the files it documents, so a fork gets it too.

## why it's built this way

home-manager owns firefox instead of the system because only home-manager writes a per-profile user.js.
firefox 147+ uses ~/.config/mozilla (the xdg path) when ~/.mozilla doesn't exist, so that's where the profile lands now.
the "profile cannot be loaded, may be missing or inaccessible" warning that dogged me for weeks came from firefox's new sqlite profile database (the StoreID) disagreeing with a hand-copied profile.
`browser.profiles.enabled = false` keeps that whole new profile-db out of the picture, so the mismatch can't happen.

extensions go in through the profile, not policy: home-manager drops the pinned signed xpis into the profile's extensions dir and `extensions.autoDisableScopes = 0` enables them with no prompt.
i moved off policy because force-install showed the "managed by your organization" banner and, worse, the managed-storage key it carried re-applied uBlock's config on every launch and wiped whatever i changed in the browser.
now uBlock's config is mine: i import ublock-adminsettings.json once and it sticks.
the cost is a fresh profile starts on uBlock's defaults until i do that import.

locale is pinned to en-US so firefox stops nagging me to install the en-CA/en-GB language packs.

## turning it on in a fork

the hardening is a toggle, a fork doesn't copy anything. it flips `arkenfox = true` in its flake common (or per host) and gets my profile.
to make it your own:

- swap `configs/firefox/user-overrides.js` for your own prefs. keep the arkenfox base or refresh it, your call.
- replace `ublock-adminsettings.json` with your own (uBlock dashboard, backup to file, drop the timeStamp line).
- the extension ids and the pinned uBlock url/hash are mine, change them in `home/optional/arkenfox.nix`.

firefox is the default browser whether or not arkenfox is on, a host can set a different default in its own home file.

## handing it to a non-nix friend

the nix setup assembles the profile (writes user.js, installs the extensions, sets the search engines), none of which happens on a normal linux box.
there's no policy to lean on anymore, so this is a manual checklist, not a generated bundle.
`configs/firefox/README.md` walks each piece: copy user.js + user-overrides.js + updater.sh and run `./updater.sh -d` for the prefs, install uBlock from amo and import my ublock-adminsettings.json, install the theme from file, add the search engines by url.
the source files all live in `configs/firefox`, so nothing is duplicated and there's nothing to keep in sync.

## changing my settings later (note to self)

prefs are the repo's job, the browser rebuilds them from it and a live tweak won't survive a wipe.
extensions and uBlock's config are different now: nix installs the extension but its state lives in the profile and is mine, so i change uBlock in the browser and it just sticks, no nrs, no export.
by case:

uBlock filters or rules:
- change them in the uBlock dashboard, they persist on their own.
- `ublock-adminsettings.json` in the repo is only the seed a fresh profile imports by hand. it never auto-applies, can lag behind what's running.
- to bring the seed up to date: backup to file from the dashboard, drop the export over the json, delete the timeStamp line. the live browser already has the change.

arkenfox or firefox prefs:
- my own prefs (`user_pref` lines) live in `user-overrides.js`, that's the file for prefs.
- a few prefs go to nix directly (locale, theme, the profile-db toggle), in `profiles.<name>.settings` in the `programs.firefox` block of `home/optional/arkenfox.nix`.
- bumping arkenfox: `cd configs/firefox && ./updater.sh -n -d` pulls the latest arkenfox over `user.js`.
  `-n` keeps it pristine, no overrides merged in, nix appends them itself. `-d` skips the script's self-update prompt.
  review `git diff user.js`, then `nrs`.
  never run the updater against the live profile. nix owns that copy, the next switch overwrites it.

search engines:
- not prefs. firefox keeps them in its own compressed file, they can't go in user.js.
- the `search.engines` block in `home/optional/arkenfox.nix` holds the engine list and the hidden builtins.

cookie exceptions:
- keep-logged-in exceptions aren't managed anymore, that needed policy. set them in the browser, they persist.

extensions:
- the list is `extensions.packages` in `home/optional/arkenfox.nix`.
- new uBlock version: grab the url and hash from the amo api (`https://addons.mozilla.org/api/v5/addons/addon/ublock-origin/`, fields `current_version.file.url` and `.hash`) and update the fetchurl there.
- new addon: add its signed amo xpi to `extensions.packages` with its id. pin it by hash like uBlock, or keep a copy in `configs/firefox/` if it's niche.
  it has to be the signed xpi. a repack voids the signature, the profile install rejects it.

start from scratch:
- `rm -rf ~/.config/mozilla ~/.cache/mozilla`, then `nrs`. prefs, ublock and the theme come back on their own. import ublock-adminsettings.json once for the filters.
- one catch: if nothing else in the config changed, home-manager's activation unit doesn't rerun on that `nrs`. a bare wipe and rebuild can come back empty.
  any real config change fills it back in. a new machine always builds clean.
