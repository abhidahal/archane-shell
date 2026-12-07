# archane

My layer on top of [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) and
[pctrade/end4-pC](https://github.com/pctrade/end4-pC). This repo holds **only my changes**;
both upstreams are pinned in `upstream.lock` and pulled in at install time.

```bash
git clone <this repo> ~/archane && ~/archane/install.sh
```

The installer runs end-4's own `./setup install`, composes the shell into
`~/.config/quickshell/archane`, installs the Hyprland layer and dotfiles, sets up zsh, then runs the post-install
steps (Neovim config, tmux plugins, npm tools, Acer Predator driver on Acer gaming laptops).

## How the layers stack

| Layer | Comes from | Notes |
|---|---|---|
| Packages, `ii` shell, end-4's Hyprland config | end-4 (`~/.cache/archane/dots-hyprland`) | its Hyprland config lives in `~/.config/hypr-end4` |
| My Hyprland config | `hypr/` (complete tree, none of end-4's defaults loaded) | `~/.config/hypr` → symlink to this dir |
| Shell base | end4-pC at `PC_REF` | — |
| Edits to pC files | `quickshell/patches/*.patch` | applied with `git am --3way` |
| New QML files / scripts / assets | `quickshell/overlay/` | copied over the result |
| My other dotfiles | `dots/` (only files that differ from end-4) | copied into `$HOME` after end-4 installs |

### Switching Hyprland configs

```bash
archane hypr toggle          # or Ctrl+Super+Alt+F12 in either config
archane hypr use end4        # end-4's config + its qsConfig (ii)
archane hypr use archane     # my config + qsConfig "archane"
```

`~/.config/hypr` is a symlink, so Hyprland, hypridle, hyprlock, matugen and quickshell keep using
the usual path. A switch re-points it, carries the generated files (`colors.lua`, hyprlock colours,
monitors/workspaces) across, runs `Hyprland --verify-config` (refusing the switch on errors), then
reloads Hyprland and restarts quickshell/hypridle. Startup execs and plugins apply on the next login.

Because `~/.config/hypr` points straight at `hypr/` here, editing the live config edits the repo.
end-4's installer always runs with the link pointing at `hypr-end4`, so it can't touch `hypr/`.

`~/.config/quickshell/archane` is **generated**. Never edit it; edit the patches or the overlay.

Rule of thumb: if pC already has the file, change it with a **patch** (you keep getting pC's fixes);
if the file is new, put it in the **overlay**.

## Everyday commands

```bash
archane edit                 # editable pC checkout at .work/end4-pC, my patches as commits
git -C .work/end4-pC commit -am "bar: notch hover"   # one commit = one patch
archane save                 # commits → quickshell/patches/
archane build                # compose + install the shell; then Ctrl+Super+R
archane dots pull            # copy live edits of tracked dotfiles back into dots/
archane zsh                  # oh-my-zsh + plugins (256color, autosuggestions, syntax-highlighting), login shell
archane post-install         # nvim config (avim), tmux tpm, npm tools, Acer Predator driver; skips what's done

archane sync pc              # move pC pin to latest, rebase my patches; stops on conflicts
archane sync --continue      # after resolving a conflict in .work/end4-pC
archane sync end4            # move end-4 pin; lists end-4 changes to files I own
archane install --update     # apply a new end-4 pin (install-files + build + hypr)
archane status
```

The in-shell "update dots" button (pC's `DotsUpdater`) is patched to run `archane sync pc && archane build`.

## Secrets

Never commit tokens. `~/.config/zsh/secrets.zsh` (untracked, mode 600) is sourced by `.zshrc`.
