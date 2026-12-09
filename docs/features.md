# Features

[← After install](after-install.md) · [README](../README.md) · next: [Keybindings →](keybindings.md)

## Dynamic island

The pill in the middle of the bar. At rest it shows the **time** and only what's active, shared out
around it so the island stays tight and the clock stays centred:

| Indicator | Shows when | Click |
|---|---|---|
| dot / wave visualizer, 🎵 when paused | music is playing | notch Media tab · middle: play/pause · scroll: next/prev |
| 📦 + count | Docker is reachable (dimmed with nothing running) | container picker |
| 🔒 VPN, 📶 Wi-Fi off (red) | VPN connected / no network | — |
| 🔇 🎙 | speakers / mic muted | — |
| ☕ ⌨ 🌙 🎮 | keep-awake, keyboard clicks, night light, game mode | — |
| ⚡ / ✨ | anti-flashbang / another screen shader | — |
| 🔔 + count | unread notifications (or the paused bell in Do Not Disturb) | notification list |

Music always starts the left side and notifications end the right; everything else fills whichever
side is lighter.

**Takes over briefly** for: battery low / critical / plugged in, volume & brightness changes,
screen recording (stop button + timer), and a **track change** (waveform, album art, title, artist).

**Timers** (Pomodoro, countdown, stopwatch) sit in their own pills *outside* the island - Pomodoro and
countdown on the left, stopwatch on the right. Click to pause/resume, right-click for the Tools tab.

## Notch

<kbd>Super</kbd> + <kbd>Esc</kbd> expands the island into a dashboard:

| Tab | |
|---|---|
| **Home** | greeting, uptime, quick toggles (Docker, keep-awake, layout, power profile) |
| **AI** | chat (Gemini, OpenAI-compatible, Mistral, Ollama) |
| **Quick** | Wi-Fi, Bluetooth, audio, night light, VPN, shaders, power profile… |
| **Tools** | screenshot, record, OCR, Lens, translate, colour picker, clipboard, emoji, song ID, on-screen keyboard; dev converter; **Pomodoro / Stopwatch / Countdown** |
| **Notes** | quick notes |
| **Media** | player + per-app output / input mixers |
| **PRs** | GitHub PR review queue (when enabled - see [After install](after-install.md#5-archane-features-that-need-you)) |

The notch also hosts the **notification list** (<kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>N</kbd>), the
**session menu** (<kbd>Super</kbd> + <kbd>Backspace</kbd>) and the pickers below.

## Session menu

<kbd>Super</kbd> + <kbd>Backspace</kbd>, in the notch. Ordered from harmless to destructive so a
stray key can't shut you down:

`Task Manager | Lock · Sleep · Hibernate | Logout · Firmware · Reboot | Shutdown`

Opens on **Lock**; ←/→ stop at the ends (no wrap-around), Home/End jump, Enter selects, Esc closes.
A running download or package manager shows a warning before session-ending actions.

## Cheatsheet

<kbd>Super</kbd> + <kbd>/</kbd> - a floating window with two tabs (<kbd>Ctrl</kbd> + <kbd>Tab</kbd>):

- **Keybinds** - live from Hyprland, grouped into sections, related binds together and ordered by
  where keys sit on the keyboard. Searchable.
- **Commands** - every alias, function, builtin and binary in your shell. Enter copies, Space shows
  `tldr` / the alias expansion / the function body, P pins favourites.

## Search

<kbd>Alt</kbd> + <kbd>Space</kbd>. Prefixes (configurable in Settings → Search): `>` apps, `/` actions,
`;` clipboard, `.` emoji, `,` symbols, `=` calculator, `:` shell command, `?` web search, `<` keybinds.
Shortcuts straight into a mode: <kbd>Super</kbd> + <kbd>V</kbd> clipboard, <kbd>Super</kbd> + <kbd>.</kbd> emoji,
<kbd>Alt</kbd> + <kbd>;</kbd> shell command.

## Screenshots & recording

- <kbd>Print</kbd> - select a region. It's copied, saved (if a save folder is set) and shown in a
  **preview card** bottom-left for 5 s: **Copy · Edit** (Gradia / Satty / Swappy) **· Folder · Delete**.
  Click the thumbnail to edit, middle-click to delete, drag it into any app.
- <kbd>Alt</kbd> + <kbd>Print</kbd> OCR to clipboard · <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>Print</kbd> Google Lens.
- <kbd>Super</kbd> + <kbd>R</kbd> record a region; + <kbd>Shift</kbd> the whole screen; + <kbd>Alt</kbd> + <kbd>Shift</kbd> with sound.

## Developer tools

| | |
|---|---|
| **PR reviews** <kbd>Super</kbd> + <kbd>G</kbd> | review queue by status (needs review, changes requested, awaiting merge…), reminders, open PR / Obsidian note |
| **Docker** <kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>D</kbd> | pick a container → logs, shell, start, stop, restart, remove; or a Compose project → up, down, logs… (Podman works too) |
| **Pickers** | <kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>T</kbd> tmux · <kbd>S</kbd> SSH hosts · <kbd>P</kbd> files in the repo · <kbd>;</kbd> snippets |
| **Focus mode** <kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>F</kbd> | keep-awake + silence notifications |
| **Dropdown terminal** <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>Enter</kbd> | |
| **Pin board** <kbd>Super</kbd> + <kbd>Q</kbd> | pinned files / text |

## Look & feel

- **Material You** colours from the wallpaper (<kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>W</kbd>) applied to the
  shell, Hyprland borders, GTK, Qt/KDE, kitty, fuzzel, lazygit… automatically.
- Screen shaders (Quick → Shaders) incl. **anti-flashbang** (dims bright screens).
- **Keyboard click sounds** <kbd>Super</kbd> + <kbd>K</kbd>.
- Night light <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>N</kbd>, keep-awake <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>I</kbd>.

## Two configs

<kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>F12</kbd> switches between archane and end-4's
original config (with its own `ii` shell) - handy for comparing or if something breaks.

All the binds: **[Keybindings →](keybindings.md)**
