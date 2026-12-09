# Troubleshooting

[← Maintaining](maintaining.md) · [README](../README.md)

Real problems hit on this setup and how they were fixed. Start with the shell log - most shell
problems print a clear error there:

```bash
qs log "$(ls -td /run/user/$UID/quickshell/by-id/*/ | head -1)log.qslog" | grep -E "ERROR|WARN" | tail -20
```

## The bar / shell is gone

- Restart it: <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>B</kbd>, or `qs -c archane & disown`.
- If it dies again immediately, the log shows `Failed to load configuration … caused by …` with the
  file and line. Usually a QML error from a recent edit → fix it in `quickshell/overlay/` or the
  patch, `archane build`, restart.
- Still stuck: <kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>F12</kbd> switches to end-4's config with its own shell.

## None of my Hyprland settings apply

Gaps, rounding, keybinds all at defaults → Hyprland isn't loading `~/.config/hypr/hyprland.lua`.
Check `echo $HYPRLAND_CONFIG` - it must be empty. Something exported it before
(`~/.config/zsh/conf.d/archane/env.zsh`), which made Hyprland autogenerate and load
`~/.local/share/hypr/hyprland.conf` instead. Remove the export, log out and back in.
`archane hypr status` / `archane hypr verify` show what's active.

## kitty opens with "Invalid color name: '#$term0 #'"

The terminal theme was generated with an empty colour file
(`~/.local/state/quickshell/user/generated/material_colors.scss` is 0 bytes). Cause:
`ILLOGICAL_IMPULSE_VIRTUAL_ENV` wasn't set, so the colour generator couldn't find its Python venv.
It's set in `hypr/hyprland/env.lua`; after that, restart the shell and regenerate:

```bash
~/.config/quickshell/archane/scripts/colors/switchwall.sh --noswitch
```

## Screenshots are saved but won't open (0-byte files)

The temp capture couldn't be written - a shared `/tmp/quickshell` owned by the other user account.
Fixed by per-user temp dirs (`/tmp/quickshell-$USER`, patch 0028). If it recurs, check
`ls -ld /tmp/quickshell*` for a directory you don't own that the shell still writes to.
Also check where screenshots go: Settings → Services → screenshot save path.

## "GitHub unavailable" in the PR tab

Usually *not* auth: the tracker script crashed. Run it by hand to see why:

```bash
python3 ~/.config/quickshell/archane/scripts/dev/pr-tracker.py ~/.config/illogical-impulse/dev-reviews.json
gh auth status
```

(It once failed on a `/tmp/quickshell/dev` cache owned by the other user - now per-user.)

## Docker picker: "No reachable docker/podman daemon"

You're not in the `docker` group, or the daemon isn't running:

```bash
docker ps                                  # "permission denied" → group problem
sudo usermod -aG docker "$USER"            # then log out and back in
sudo systemctl enable --now docker
```

## Keyboard click sounds (Super+K) do nothing

The player isn't built, or there's no sound pack:

```bash
ls ~/contained_apps/uv/wayclick/.build_marker_v10 ~/.config/wayclick/audio_pack_1/config.json
~/.config/quickshell/archane/scripts/keyboard/wayclick.sh --setup    # in a terminal
id -nG | grep -w input                                               # needs the input group
```

## A shell toggle (shader, layout, game mode…) doesn't take effect

Shell settings are written to `hypr/hyprland/shellOverrides/main.lua`, which Hyprland doesn't watch.
The shell reloads Hyprland after each change (patch 0033); if something still sticks, `hyprctl reload`.

## A popup asks to kill `kded6`

The shell's conflict check: `kded6` (a KDE background service, started by some KDE apps) fights the
shell's system tray. **Yes** kills it once, **Always** does it automatically from now on.

## Alt+; (shell command) / another shortcut does nothing

The key may be bound but nothing in the shell listens for that event. Check the bind and its
target:

```bash
hyprctl binds -j | grep -i -A3 '"key": "semicolon"'
grep -rn 'name: "overviewShellCommand"' ~/.config/quickshell/archane
```

## Known conflict

<kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>I</kbd> is bound twice - *Toggle Idle Inhibitor* (keep-awake)
and *Toggle settings* - so it does both. Rebind one of them in `hypr/hyprland/keybinds.lua`.
