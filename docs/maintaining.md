# Maintaining & updating

[← Keybindings](keybindings.md) · [README](../README.md) · next: [Troubleshooting →](troubleshooting.md)

## How the layers stack

| Layer | Comes from | Ends up in |
|---|---|---|
| Packages, Python venv, end-4's Hyprland config + `ii` shell | end-4/dots-hyprland at `END4_REF` (`~/.cache/archane/dots-hyprland`) | system, `~/.config/hypr-end4` |
| Shell base | end4-pC at `PC_REF` (`~/.cache/archane/end4-pC.git`) | — |
| Edits to end4-pC files | `quickshell/patches/*.patch`, applied with `git am --3way` | `~/.config/quickshell/archane` |
| New shell files | `quickshell/overlay/`, copied over the result | `~/.config/quickshell/archane` |
| My Hyprland config | `hypr/` (complete tree; none of end-4's defaults loaded) | `~/.config/hypr` → **symlink** to `hypr/` |
| My other dotfiles | `dots/` (only files that differ from end-4) | copied into `$HOME` |

Both pins live in `upstream.lock` and only change through `archane sync` (or by hand to roll back).

**The golden rule:** `~/.config/quickshell/archane` is generated - every `archane build` recreates it.
Never edit it. And only committed + pushed work reaches a fresh machine.

## Making changes

| Changing… | Edit | Then |
|---|---|---|
| a **new** shell file (widget, service, script) | `quickshell/overlay/<same path as in the shell>` | `archane build` |
| an **existing** end4-pC file | `archane edit` → change it in `.work/end4-pC` → `git commit` there → `archane save` | `archane build` |
| Hyprland config / keybinds | `hypr/` (already live through the symlink) | `hyprctl reload` |
| other dotfiles | edit them live, then `archane dots pull` | — |
| packages / setup steps | `bin/archane`: `ARCHANE_PACKAGES`, `ARCHANE_AUR_PACKAGES`, `post_*` functions | — |
| docs | `docs/`, `README.md` | — |

Rule of thumb: if end4-pC already has the file, change it with a **patch** (you keep getting pC's
fixes to the rest of it); if the file is new, put it in the **overlay**.

After `archane build`, restart the shell (<kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>B</kbd>) and check
the log for errors:

```bash
qs log "$(ls -td /run/user/$UID/quickshell/by-id/*/ | head -1)log.qslog" | grep ERROR
```

Then commit and push `~/archane`.

### Patches in detail

`.work/end4-pC` is an editable end4-pC checkout: the pinned commit plus **one commit per patch**.

```bash
archane edit                                   # creates/refreshes .work/end4-pC
# edit files there, then one commit per change - the message becomes the patch name:
git -C .work/end4-pC commit -am "island: show the waveform on the left"
archane save                                   # commits → quickshell/patches/NNNN-*.patch
archane build
```

`archane save` refuses while `.work/end4-pC` has uncommitted changes - commit or discard them first.
Commit only the files you mean to (`git commit -- path`) if other experiments are lying around.

### Everyday commands

```bash
archane build [--dry-run]    # compose + install the shell
archane dots pull            # copy live edits of tracked dotfiles back into dots/
archane dots install         # copy dots/ into $HOME (backs up what it replaces)
archane hypr toggle          # archane ⇄ end-4 config (also Ctrl+Super+Alt+F12)
archane hypr verify          # Hyprland --verify-config on the active config
archane post-install         # re-run the post-install steps
archane status               # pins, patches, overlay, dotfiles, active config, work tree state
```

## When end4-pC updates

```bash
archane sync pc              # move to pC's latest commit   (or: archane sync pc <commit>)
```

1. Lists the new pC commits.
2. Replays my patches on top (`git rebase`).
   - **Clean** → patches re-saved, new `PC_REF` written to `upstream.lock`.
   - **Conflict** → it names the files. Fix them in `.work/end4-pC`, `git add` them,
     `git -C .work/end4-pC rebase --continue`, then `archane sync --continue`.
     Back out with `git -C .work/end4-pC rebase --abort`.
3. `archane build`, restart the shell, **check the log**, try the features you touch, commit.

> [!WARNING]
> Overlay files aren't replayed like patches. If pC renames a property, service or file that an
> overlay file uses, the build still succeeds but the shell logs errors (or fails to load) at
> startup. Always restart and check after a pC update.

The in-shell "update dots" button (pC's `DotsUpdater`) is patched to run `archane sync pc && archane build`.

## When end-4 updates

```bash
archane sync end4            # move END4_REF to end-4's latest
archane install --update     # apply it: end-4's install-files + build + relink, no full installer
```

- `sync` prints what end-4 changed in **its** Hyprland config. My config (`hypr/`) is a complete
  copy, so nothing reaches it automatically - copy what you want into `hypr/` by hand.
- It also warns when end-4 changed a dotfile I override in `dots/`.
- New packages from end-4 come in through `install --update`.

`archane sync` with no argument does both (end-4 first, then pC).

## Rolling back

Set an older commit in `upstream.lock` (`END4_REF` / `PC_REF`), then `archane build` (pC) or
`archane install --update` (end-4). `git log -p upstream.lock` has every past pin.
The simplest rollback after a bad pC sync is git itself: `git checkout <old commit> -- upstream.lock quickshell/patches`
restores the old pin *and* the patches that matched it, then `archane build`. (`.work/end4-pC` isn't
reset by this - delete it and run `archane edit` to recreate it on the old pin before editing again.)

## Conventions & gotchas

- **Two accounts share the machine.** Never write to a fixed `/tmp/...` path or find processes with
  `pidof`/bare `pgrep` - use per-user paths (`/tmp/quickshell-$USER`, `$XDG_RUNTIME_DIR`) and
  `pgrep -u "$USER"`. Both broke things before (empty screenshots, "GitHub unavailable").
- The shell's Python scripts need **`ILLOGICAL_IMPULSE_VIRTUAL_ENV`** (set in `hypr/hyprland/env.lua`).
  Without it wallpaper colours and the kitty theme silently break.
- Never export **`HYPRLAND_CONFIG`** - Hyprland then ignores `hyprland.lua`.
- **QML**: don't name your own properties `left`, `right`, `icon`, `text`… - overriding a built-in
  (FINAL) property stops the *whole* shell from loading. `qs ipc call` also reserves names like
  `show` for IPC functions.
- Shell settings write `hypr/hyprland/shellOverrides/main.lua`, which Hyprland doesn't watch - the
  shell reloads Hyprland after each write (patch 0033).
- Keybind descriptions use `"Category: Name"`; that's how the cheatsheet groups them. Section
  order, icons and display-only rows come from `~/.config/hypr/cheat_categories.json`, written by
  the `hl.cheat` DSL in `hypr/hyprland/lib/init.lua`.
- Never commit tokens. `~/.config/zsh/secrets.zsh` (untracked, mode 600) is sourced by `.zshrc`.

Next: [Troubleshooting →](troubleshooting.md)
