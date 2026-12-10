# Maintaining & updating

[← Keybindings](keybindings.md) · [README](../README.md) · next: [Troubleshooting →](troubleshooting.md)

- [How it's built](#how-its-built) · [Making changes](#making-changes) · [Before you push](#before-you-push)
- [When end4-pC updates](#when-end4-pc-updates) · [When end-4 updates](#when-end-4-updates) · [Rolling back](#rolling-back)
- [Conventions & gotchas](#conventions--gotchas)

## How it's built

| Layer | Source | Ends up in |
|---|---|---|
| Packages, Python venv, end-4's Hyprland config and `ii` shell | end-4/dots-hyprland at `END4_REF` (cached in `~/.cache/archane/dots-hyprland`) | the system, `~/.config/hypr-end4` |
| Shell base | end4-pC at `PC_REF` (cached in `~/.cache/archane/end4-pC.git`) | (used by the build) |
| Edits to end4-pC files | `quickshell/patches/*.patch`, applied with `git am --3way` | `~/.config/quickshell/archane` |
| New shell files | `quickshell/overlay/`, copied on top | `~/.config/quickshell/archane` |
| Hyprland config | `hypr/`, a complete tree (none of end-4's defaults are loaded) | `~/.config/hypr`, a **symlink** to `hypr/` |
| Other dotfiles | `dots/` (only files that differ from end-4's) | symlinked into `$HOME`; app-written ones (`DOTS_COPY_ONLY` in `bin/archane`) copied |

Both pins live in `upstream.lock`; `archane sync` moves them forward.

Two rules follow from this:

1. **`~/.config/quickshell/archane` is generated.** Every `archane build` recreates it from the pin,
   the patches and the overlay, so edits made there are lost.
2. **Only committed and pushed work reaches a new machine.** The live `hypr/` symlink makes it easy
   to forget that edits there are uncommitted repo changes.

## Making changes

| To change… | Edit | Then |
|---|---|---|
| a **new** shell file (widget, service, script) | `quickshell/overlay/`, at the same path it has in the shell | `archane build` |
| an **existing** end4-pC file | it in `.work/end4-pC` (see below) | `archane save`, `archane build` |
| Hyprland config or keybinds | `hypr/` (already live through the symlink) | `hyprctl reload` |
| other dotfiles | the live file in `$HOME` (it's a symlink into `dots/`) | nothing, just commit. App-written ones: `archane dots pull` |
| packages or setup steps | `bin/archane`: `ARCHANE_PACKAGES`, `ARCHANE_AUR_PACKAGES`, the `post_*` functions | nothing |
| docs | `docs/`, `README.md` | `bin/gen-keybindings-doc` if binds changed |

If end4-pC already has the file, change it with a **patch**: you keep receiving pC's fixes to the
rest of the file. If the file is new, put it in the **overlay**.

### Patches

`.work/end4-pC` is an editable checkout of end4-pC: the pinned commit plus **one commit per patch**.

```bash
archane edit                                    # create .work/end4-pC if it doesn't exist
# change files in .work/end4-pC, then commit (the message becomes the patch name):
git -C .work/end4-pC commit -m "island: show the waveform on the left" -- modules/ii/bar/DiMedia.qml
archane save                                    # all commits → quickshell/patches/NNNN-*.patch
archane build
```

`archane save` refuses while `.work/end4-pC` has uncommitted changes; commit or discard them first.
Name the files in `git commit -- <files>` so stray experiments don't end up in a patch.

### Everyday commands

```bash
archane build [--dry-run]    # compose and install the shell
archane dots pull            # copy app-written dotfiles (gtk.css, htoprc, ...) back into dots/
archane dots install         # link dots/ into $HOME, seed app-written ones (backs up what it replaces)
archane hypr toggle          # archane ⇄ end-4 config (Ctrl+Super+Alt+F12)
archane hypr verify          # Hyprland --verify-config on the active config
archane post-install         # re-run the post-install extras
archane status               # pins, patches, overlay, dotfiles, active config, work tree
```

## Before you push

1. `archane build`, then restart the shell (<kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>B</kbd>).
2. Check the log is clean:
   ```bash
   qs log "$(ls -td /run/user/$UID/quickshell/by-id/*/ | head -1)log.qslog" | grep ERROR
   ```
3. Try the feature you changed.
4. Binds changed? Run `bin/gen-keybindings-doc`. Docs out of date? Update them.
5. `archane status` should show the work tree clean, then commit and push `~/archane`.

## When end4-pC updates

```bash
archane sync pc              # move to pC's latest commit   (or: archane sync pc <commit>)
```

1. It lists the new pC commits.
2. It replays your patches on top of them.
   - **Clean:** the patches are re-saved and the new `PC_REF` is written to `upstream.lock`.
   - **Conflict:** it names the files. Fix them in `.work/end4-pC`, `git add` them, run
     `git -C .work/end4-pC rebase --continue`, then `archane sync --continue`.
     To give up: `git -C .work/end4-pC rebase --abort`.
3. Then go through [Before you push](#before-you-push).

> [!WARNING]
> The overlay isn't replayed like the patches. If pC renames a property, service or file that an
> overlay file relies on, the build still succeeds, but the shell logs errors, or won't load at all.
> Always restart and check the log after a pC update.

The shell's built-in "update dots" button (pC's `DotsUpdater`) is patched to run
`archane sync pc && archane build`.

## When end-4 updates

```bash
archane sync end4            # move END4_REF to end-4's latest
archane install --update     # apply it: end-4's install-files, rebuild, relink (not the full installer)
```

- `sync` prints what end-4 changed in **its** Hyprland config. `hypr/` is a complete copy, so none of
  that arrives automatically; copy over what you want by hand.
- It also warns when end-4 changed a dotfile that `dots/` overrides.
- New packages from end-4 arrive through `install --update`.

`archane sync` with no argument does both: end-4 first, then pC.

## Rolling back

Every pin is in git history (`git log -p upstream.lock`). To undo a bad **pC** update:

1. Restore the old pin *and* the patches that went with it:
   ```bash
   git checkout <commit before the sync> -- upstream.lock quickshell/patches
   ```
2. `archane build` and restart the shell.
3. Before editing patches again, recreate the work tree on the old pin:
   `rm -rf .work/end4-pC && archane edit`.

For **end-4**, set `END4_REF` in `upstream.lock` back to the old commit and run `archane install --update`.

## Conventions & gotchas

- **Multiple user accounts.** If more than one account on a machine runs archane, a fixed `/tmp/…`
  path or a bare `pidof` / `pgrep` will collide with the other user's files and processes. Use
  per-user paths (`/tmp/quickshell-$USER`, `$XDG_RUNTIME_DIR`) and `pgrep -u "$USER"`. Both have
  caused real bugs (empty screenshots, a broken PR tab).
- **`ILLOGICAL_IMPULSE_VIRTUAL_ENV`** must be set (it is, in `hypr/hyprland/env.lua`). The shell's
  Python scripts need it; without it wallpaper colours and the kitty theme break silently.
- **Never export `HYPRLAND_CONFIG`**: Hyprland then ignores `hyprland.lua`.
- **QML naming:** don't give your own properties built-in names like `left`, `right`, `icon` or
  `text`. Overriding a built-in (FINAL) property stops the *whole* shell from loading. IPC function
  names can also clash with `qs ipc` subcommands (`show` does).
- **Shell settings** are written to `hypr/hyprland/shellOverrides/main.lua`, which Hyprland doesn't
  watch; the shell reloads Hyprland after each write.
- **Keybind descriptions** use `"Category: Name"`, which is how the cheatsheet groups them. Section
  order, icons and display-only rows come from `~/.config/hypr/cheat_categories.json`, written by the
  `hl.cheat` helpers in `hypr/hyprland/lib/init.lua`.
- **Secrets:** never commit tokens. Keep them in `~/.config/zsh/secrets.zsh` (untracked, mode 600),
  which `.zshrc` sources.

Next: **[Troubleshooting →](troubleshooting.md)**
