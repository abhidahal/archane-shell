# Troubleshooting

[← Maintaining & updating](maintaining.md) · [README](../README.md)

Problems that have actually happened on this setup, each with its symptom, cause and fix.

**First, check the shell log.** Most shell problems name the exact file and line:

```bash
qs log "$(ls -td /run/user/$UID/quickshell/by-id/*/ | head -1)log.qslog" | grep -E "ERROR|WARN" | tail -20
```

- [The bar is gone](#the-bar-is-gone)
- [None of your Hyprland settings apply](#none-of-your-hyprland-settings-apply)
- [kitty shows "Invalid color name"](#kitty-shows-invalid-color-name)
- [Screenshots are saved but won't open](#screenshots-are-saved-but-wont-open)
- [The PR tab says "GitHub unavailable"](#the-pr-tab-says-github-unavailable)
- [Docker picker: "No reachable docker/podman daemon"](#docker-picker-no-reachable-dockerpodman-daemon)
- [Super+K makes no sound](#superk-makes-no-sound)
- [A shell toggle doesn't take effect](#a-shell-toggle-doesnt-take-effect)
- [A keybind does nothing](#a-keybind-does-nothing)
- [A popup asks to kill kded6](#a-popup-asks-to-kill-kded6)
- [Super+Shift+I does two things](#supershifti-does-two-things)

---

### The bar is gone

**Cause:** the shell crashed or failed to load, usually because of a QML error after a change.
**Fix:** restart it with <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>B</kbd> (or `qs -c archane & disown`).
If it dies again straight away, the log shows `Failed to load configuration … caused by …` with the
file and line: fix it in `quickshell/overlay/` or the patch, `archane build`, restart. To get a
working desktop meanwhile, switch to end-4's config: <kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>F12</kbd>.

### None of your Hyprland settings apply

**Symptom:** gaps, rounding and keybinds are all at Hyprland's defaults.
**Cause:** Hyprland isn't loading `~/.config/hypr/hyprland.lua`. If `HYPRLAND_CONFIG` is set, Hyprland
loads that path instead, and autogenerates a default config there if nothing exists.
**Fix:** `echo $HYPRLAND_CONFIG` must print nothing. Remove any `export HYPRLAND_CONFIG=…` (it used to
live in `~/.config/zsh/conf.d/archane/env.zsh`), then log out and back in.
`archane hypr status` and `archane hypr verify` show what's active.

### kitty shows "Invalid color name"

**Symptom:** kitty opens with `Invalid color name: '#$term0 #'` and dozens more.
**Cause:** the colour file `~/.local/state/quickshell/user/generated/material_colors.scss` is empty,
so the theme kept its placeholders. The colour generator couldn't find its Python environment
because `ILLOGICAL_IMPULSE_VIRTUAL_ENV` wasn't set.
**Fix:** it's set in `hypr/hyprland/env.lua`. Restart the shell, then regenerate the colours:

```bash
~/.config/quickshell/archane/scripts/colors/switchwall.sh --noswitch
```

### Screenshots are saved but won't open

**Symptom:** screenshot files are 0 bytes.
**Cause:** the shell couldn't write its temporary full-screen capture because the temp folder belonged to
another user account on the same machine.
**Fix:** temp files are now per user (`/tmp/quickshell-$USER`). If it happens again, look for a
folder you don't own: `ls -ld /tmp/quickshell*`. Also check where screenshots are saved:
Settings → Services → screenshot save path.

### The PR tab says "GitHub unavailable"

**Cause:** usually *not* GitHub auth; the tracker script failed.
**Fix:** run it by hand to see the real error, and check auth:

```bash
python3 ~/.config/quickshell/archane/scripts/dev/pr-tracker.py ~/.config/illogical-impulse/dev-reviews.json
gh auth status
```

### Docker picker: "No reachable docker/podman daemon"

**Cause:** you're not in the `docker` group, or Docker isn't running (`docker ps` says
"permission denied" in the first case).
**Fix:**

```bash
sudo usermod -aG docker "$USER"            # then log out and back in
sudo systemctl enable --now docker
```

### Super+K makes no sound

**Cause:** the click player isn't built, there's no sound pack, or you're not in the `input` group.
**Fix:**

```bash
ls ~/contained_apps/uv/wayclick/.build_marker_v10 ~/.config/wayclick/audio_pack_1/config.json
~/.config/quickshell/archane/scripts/keyboard/wayclick.sh --setup    # run in a terminal
id -nG | grep -w input
```

### A shell toggle doesn't take effect

**Symptom:** a shader, layout or game-mode toggle in the shell doesn't change anything.
**Cause:** these settings are written to `hypr/hyprland/shellOverrides/main.lua`, which Hyprland
doesn't watch. The shell reloads Hyprland after each change.
**Fix:** if one still doesn't stick, run `hyprctl reload`.

### A keybind does nothing

**Cause:** the key is bound, but nothing in the shell listens for the event it sends.
**Fix:** check the bind, then whether the shell defines that shortcut (example: <kbd>Alt</kbd> + <kbd>;</kbd>):

```bash
hyprctl binds -j | grep -i -A4 '"key": "semicolon"'
grep -rn 'name: "overviewShellCommand"' ~/.config/quickshell/archane
```

### A popup asks to kill kded6

**Cause:** `kded6`, a KDE background service some KDE apps start, competes with the shell's system tray.
**Fix:** **Yes** stops it this time; **Always** stops it automatically from now on.

### Super+Shift+I does two things

**Cause:** it's bound twice in `hypr/hyprland/keybinds.lua`: *Toggle Idle Inhibitor* (keep-awake) and
*Toggle settings*.
**Fix:** settings already has <kbd>Super</kbd> + <kbd>I</kbd>, so delete the
`hl.bind("SUPER + SHIFT + I", … settingsToggle …)` line, or rebind one of them.
