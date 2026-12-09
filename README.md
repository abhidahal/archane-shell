# archane

My layer on top of [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) and
[pctrade/end4-pC](https://github.com/pctrade/end4-pC). This repo holds **only my changes**;
both upstreams are pinned to exact commits in `upstream.lock` and pulled in at install time.

```
end-4/dots-hyprland   packages, Python env, end-4's own Hyprland config + "ii" shell
        │             (used for packages and as a fallback config)
        ▼
pctrade/end4-pC       the Quickshell shell base
        │
        ▼
archane (this repo)
  quickshell/patches/   edits to end4-pC's own files (one patch per change)
  quickshell/overlay/   new files end4-pC doesn't have (widgets, services, scripts)
  hypr/                 my complete Hyprland config (Lua)
  dots/                 my other dotfiles (zsh, kitty, wayclick sound pack, ...)
  bin/archane           installer / builder / updater
```

## Install on a fresh machine

```bash
git clone <this repo> ~/archane && ~/archane/install.sh
```

Run it from a terminal - it asks before anything that needs `sudo`. Steps:

1. **end-4's installer** (`./setup install`): packages, fonts, the shell's Python venv. Its prompts are its own.
2. **Build the shell**: end4-pC at the pinned commit + every patch + the overlay → `~/.config/quickshell/archane`.
3. **Dotfiles**: `dots/` copied into `$HOME` (anything replaced is backed up to `~/.local/state/archane/backup/`), then zsh.
4. **Switch Hyprland to archane**: `~/.config/hypr` → symlink to `hypr/`, verified with `Hyprland --verify-config`.
5. **Post-install** (each step skips what's already done):
   - Neovim config, tmux plugin manager, npm tools; Acer Predator driver (Acer gaming laptops only)
   - feature packages end-4 doesn't install: `tmux github-cli docker satty grim ffmpeg easyeffects`, AUR: `gradia zen-browser-bin`
   - Docker: enable the service, add you to the `docker` group
   - keyboard click sounds: builds the player (sound pack ships in `dots/.config/wayclick/`)

Then **log out and in** with the regular "Hyprland" session (not UWSM). By hand, if you want them:
`gh auth login` (PR reviews tab), Ollama + a model (AI summary of selected text).

## Using it

| | |
|---|---|
| **Super+/** | floating cheatsheet: live keybinds + shell command palette (Ctrl+Tab switches) |
| **Super+Backspace** | session actions in the notch (arrows + Enter) |
| **Super+Esc** | notch dashboard (Home, AI, Quick, Tools, Notes, Media, PRs) |
| **Super+Alt+N** / **Super+G** | notification list / GitHub PR reviews |
| **Ctrl+Super+D** | Docker / Podman container picker (also: click the 📦 in the island) |
| **Super+K** | keyboard click sounds |
| **Print** | region screenshot → preview card (Copy / Edit / Folder / Delete) |
| **Ctrl+Super+R** | restart the shell |
| **Ctrl+Super+Alt+F12** | switch to end-4's config and back |

The **dynamic island** hugs its content with the time in the middle: indicators (music, Docker,
mutes, keep-awake, night light, VPN, notifications, …) are shared out between both sides. Running
timers (Pomodoro, countdown, stopwatch - notch **Tools**) sit in their own pills beside it.

Your own keybinds go in `~/.config/hypr/custom/keybinds.lua` (that's `hypr/custom/` here).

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

## Maintaining it

`~/.config/quickshell/archane` is **generated** - every `archane build` recreates it. Never edit it.

| Changing… | Edit | Then |
|---|---|---|
| a **new** shell file | `quickshell/overlay/<same path as in the shell>` | `archane build` |
| an **existing** end4-pC file | `archane edit` → change it in `.work/end4-pC` → `git commit` there → `archane save` | `archane build` |
| Hyprland config / keybinds | `hypr/` (already live through the symlink) | `hyprctl reload` |
| other dotfiles | edit live, then `archane dots pull` | — |
| packages / setup steps | `bin/archane`: `ARCHANE_PACKAGES`, `ARCHANE_AUR_PACKAGES`, `post_*` | — |

Rule of thumb: if pC already has the file, change it with a **patch** (you keep getting pC's fixes);
if the file is new, put it in the **overlay**. After `archane build`, Ctrl+Super+R. Then commit and
push - only committed work reaches a fresh machine.

`.work/end4-pC` is an editable pC checkout with one commit per patch on top of the pinned commit.
`archane save` exports those commits to `quickshell/patches/` and refuses while that checkout has
uncommitted changes.

```bash
archane edit                 # editable pC checkout at .work/end4-pC, my patches as commits
git -C .work/end4-pC commit -am "bar: notch hover"   # one commit = one patch
archane save                 # commits → quickshell/patches/
archane build                # compose + install the shell; then Ctrl+Super+R
archane dots pull            # copy live edits of tracked dotfiles back into dots/
archane zsh                  # oh-my-zsh + plugins, login shell
archane post-install         # the post-install steps above; skips what's done
archane status               # pins, patches, overlay, dotfiles, active Hyprland config
```

### When end4-pC updates

```bash
archane sync pc              # move the pin to pC's latest (or: archane sync pc <commit>)
```

It lists the new commits and replays my patches onto them. Clean → patches re-saved, new pin
written to `upstream.lock`. Conflict → it lists the files: fix them in `.work/end4-pC`,
`git add`, `git rebase --continue` there, then `archane sync --continue`
(or back out: `git -C .work/end4-pC rebase --abort`). Then `archane build`, test, commit.

Overlay files aren't replayed like patches: if pC renames something an overlay file uses, the build
still succeeds but the shell logs errors at load. Always restart and check after an update.

### When end-4 updates

```bash
archane sync end4            # move the end-4 pin
archane install --update     # apply it (install-files + build + hypr), no full installer
```

My Hyprland config is a complete copy, so end-4's config changes don't reach it automatically:
`sync` prints what end-4 changed in its Hyprland config - copy what you want into `hypr/` by hand.
It also warns when end-4 changed a dotfile I override in `dots/`. `archane sync` alone does both
(end-4 first, then pC).

### Rolling back

Set an older commit in `upstream.lock`, then `archane build` (pC) or `archane install --update`
(end-4). `git log upstream.lock` has every past pin.

The in-shell "update dots" button (pC's `DotsUpdater`) is patched to run `archane sync pc && archane build`.

### Gotchas

- **Two accounts on one machine**: never write to a fixed `/tmp/...` path or find processes with
  `pidof` - use per-user paths (`/tmp/quickshell-$USER`, `$XDG_RUNTIME_DIR`) and `pgrep -u "$USER"`.
- The shell's scripts need `ILLOGICAL_IMPULSE_VIRTUAL_ENV` (set in `hypr/hyprland/env.lua`);
  without it wallpaper colours and the kitty theme silently break.
- Never set `HYPRLAND_CONFIG` - it makes Hyprland ignore `hyprland.lua`.
- In QML, don't name your own properties `left`, `icon`, … - clashing with a built-in property
  stops the whole shell from loading. Check with `qs log` after a build.

## Secrets

Never commit tokens. `~/.config/zsh/secrets.zsh` (untracked, mode 600) is sourced by `.zshrc`.
