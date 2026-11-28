# colors

what sets the colors right now, plus the old hand-tuned forest palette in case it's ever wanted back.

## what's live

stylix themes everything from one base16 bundle, `gruvbox-material-dark-medium`, set in `modules/stylix.nix` with no overrides.
apps with a stylix target follow it on their own: ghostty, zathura, gtk, fzf, lazygit, swaylock, bat, btop and the rest.
starship uses plain named colors (green, red, blue). those follow the terminal palette too.

a few apps pick palette slots themselves, still no hex anywhere:

| app | where | slots |
| --- | --- | --- |
| niri borders | `home/niri.nix` | base0F focused, base02 unfocused, base08 urgent |
| ashell | `home/ashell.nix` | base05 text, base0F primary, base0B success, base0A warning and the workspace pills, base08 danger. background base00 at 60% brightness, computed in nix |
| fuzzel | `home/fuzzel.nix` | border pulled to base0F, the rest from stylix's fuzzel target |
| power menu | `home/wlogout.nix` | no stylix target. base00 dimmed background, base01 buttons, base02 border and hover, base0F focus fill with base00 text and icons, base05 text and icons |
| laptop menu | `home/optional/laptop.nix` | own ini file the target can't reach, same mapping as fuzzel: base00 background, base05 text, base0A match, base02 selection, base0F border |
| nvim | `home/nvim.nix` | all 16 slots exported as lua, `lua/plugins/colorscheme.lua` hands them to base16-nvim |
| mangohud | `home/optional/gaming.nix` | base05 text, base00 background, base0B gpu, base0D cpu, its own low alpha kept |

off stylix on purpose:

- neovim target: only writes into the unused `programs.neovim` wrapper, the palette goes through the lua export above instead.
- firefox: the "natural forest green" theme is a real firefox extension with its own colors, the target would fight it.
- mangohud target: forces its own opacity along with the colors. colors pulled by hand instead.
- rofi, blender, forge, gdu: not installed, stylix would theme them anyway.

## the old forest palette

the look before stylix: forest green, burnt orange and brown on dark backgrounds.
the accent shifted per surface (sway borders brown, waybar orange, starship green and orange), never one tight palette.
the old waybar stylesheet is in git history, `configs/waybar/archive/style-hand-tuned-forest.css`, removed with the sway stack.

| hex | rough name | used for |
| --- | --- | --- |
| #6A5535 | brown | sway focused border |
| #3A2210 | dark brown | sway unfocused border |
| #cc3333 | red | sway urgent border |
| #ffffff | white | sway focused/urgent text |
| #888888 | grey | sway unfocused text |
| #d4783a | orange | waybar primary accent (text, clock, focused workspace, connectivity icons) |
| #AA6A42 | brown-orange | waybar workspace hover text |
| #7d9470 | sage | waybar pill border, hover background |
| #a8b898 | pale green | waybar idle workspace dots |
| #6b8a62 | muted green | waybar persistent workspace dots |
| #9aaa88 | grey-green | waybar muted/disconnected icons |
| #0f2910 | dark green | waybar pill background (at 80%) |
| #346b30 | forest green | starship prompt, success |
| #bc4e20 | burnt orange | starship prompt, error |
| #585858 #6b6b6b #999999 | lifted greys | computer icon overlay |

the same palette as base16 slots, the way it sat in `modules/stylix.nix` before the bundle:

| slot | hex | role |
| --- | --- | --- |
| base00 | 16120b | background |
| base01 | 2a1c0e | lighter background |
| base02 | 3a2210 | selection, dark brown |
| base03 | 6a5535 | comments, brown |
| base04 | 9a8f80 | dim foreground |
| base05 | d8cfc0 | foreground |
| base06 | e8e2d5 | light foreground |
| base07 | f5f1e8 | lightest |
| base08 | cc3333 | red |
| base09 | d4783a | orange accent |
| base0A | c9a554 | yellow |
| base0B | 6b8a62 | green |
| base0C | 7d9470 | cyan slot, sage |
| base0D | 8a9bab | blue slot, grey blue |
| base0E | aa6a42 | magenta slot, brown orange |
| base0F | bc4e20 | burnt orange |

## not colors (so they don't get grepped in by mistake)

- modules/optional/gaming.nix: `nixpkgs#351516` is a github issue reference.
- home/optional/gaming.nix: mangohud `alpha` and `background_alpha` are opacity.
- ghostty (home/ghostty.nix) sets no colors, they come from stylix's ghostty target.
