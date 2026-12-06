# archane

My layer on top of [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) and
[pctrade/end4-pC](https://github.com/pctrade/end4-pC). This repo holds **only my changes**;
both upstreams are pinned in `upstream.lock` and pulled in at install time.

```bash
git clone <this repo> ~/archane && ~/archane/install.sh
```

The installer runs end-4's own `./setup install`, composes the shell into
`~/.config/quickshell/archane`, installs the Hyprland layer, and links `archane` into `~/.local/bin`.

## How the layers stack

| Layer | Comes from | Where my changes live |
|---|---|---|
| Packages, Hyprland defaults, `ii` shell | end-4 (`~/.cache/archane/dots-hyprland`) | untouched |
| Shell base | end4-pC at `PC_REF` | — |
| Edits to pC/end-4 QML files | `quickshell/patches/*.patch` | applied with `git am --3way` |
| New QML files / scripts / assets | `quickshell/overlay/` | copied over the result |
| Hyprland additions | `hypr/custom/` → `~/.config/hypr/custom/` | end-4's official override hook |
| Hyprland files I fully own | `hypr/owned/` (keybinds, general, rules, hypridle, hyprlock) | replace end-4's copy |

`~/.config/quickshell/archane` is **generated**. Never edit it; edit the patches or the overlay.

Rule of thumb: if pC already has the file, change it with a **patch** (you keep getting pC's fixes);
if the file is new, put it in the **overlay**.

## Everyday commands

```bash
archane edit                 # editable pC checkout at .work/end4-pC, my patches as commits
git -C .work/end4-pC commit -am "bar: notch hover"   # one commit = one patch
archane save                 # commits → quickshell/patches/
archane build                # compose + install the shell; then Ctrl+Super+R
archane hypr                 # install hypr layer (verify-config first, auto-rollback on errors)

archane sync pc              # move pC pin to latest, rebase my patches; stops on conflicts
archane sync --continue      # after resolving a conflict in .work/end4-pC
archane sync end4            # move end-4 pin; lists end-4 changes to files I own
archane install --update     # apply a new end-4 pin (install-files + build + hypr)
archane status
```

The in-shell "update dots" button (pC's `DotsUpdater`) is patched to run `archane sync pc && archane build`.

## Hyprland notes

- `custom/env.lua` loads first and pulls in `custom/archane/cheat.lua` (the `hl.cheat.*` bind DSL).
- `custom/variables.lua` sets `qsConfig = archane`.
- My scripts live in `custom/scripts/` (end-4 never touches `custom/`); keybinds use
  `hyprScripts` for mine and `upstreamScripts` for end-4's.
