# Features

[← After install](after-install.md) · [README](../README.md) · next: [Keybindings →](keybindings.md)

- [Dynamic island](#dynamic-island) · [Notch](#notch) · [Session menu](#session-menu) · [Cheatsheet](#cheatsheet)
- [Search](#search) · [Screenshots & recording](#screenshots--recording) · [Developer tools](#developer-tools)
- [Look & feel](#look--feel) · [Two configs](#two-configs)

## Dynamic island

The pill in the centre of the bar. At rest it shows the **time** and only what's currently active.
The island wraps tightly around its content, and the indicators are shared between both sides so
the clock stays in the middle.

| Indicator | Appears when | Click |
|---|---|---|
| Dot / wave visualizer (a note when paused) | music is playing | opens the notch Media tab · middle-click: play/pause · scroll: next / previous |
| 📦 + count | Docker or Podman containers are running | container picker |
| VPN · Wi-Fi off (red) | a VPN is connected · there's no network | nothing |
| Speaker / mic muted | output or input is muted | nothing |
| Keep-awake · keyboard · moon · gamepad | idle inhibitor, keyboard click sounds, night light, game mode | nothing |
| Flash off · sparkle | anti-flashbang shader · another screen shader | nothing |
| 🔔 + count | unread notifications (a paused bell in Do Not Disturb) | notification list |

Music always opens the left side and notifications close the right; everything else goes to
whichever side is lighter.

**It briefly takes over** for battery alerts (low, critical, plugged in), volume and brightness
changes, screen recording (stop button and elapsed time), and track changes (waveform, album art,
title, artist).

**Timers** (Pomodoro, countdown and stopwatch) sit in their own pills *outside* the island:
Pomodoro and countdown on the left, stopwatch on the right. Click to pause or resume, right-click
to open the Tools tab.

## Notch

<kbd>Super</kbd> + <kbd>Esc</kbd> expands the island into a dashboard:

| Tab | Contents |
|---|---|
| **Home** | greeting, uptime, toggles for Docker, keep-awake, layout and power profile |
| **AI** | chat with Gemini, OpenAI-compatible, Mistral or Ollama models |
| **Quick** | Wi-Fi, Bluetooth, audio devices, night light, VPN, screen shaders, power profile, glass effect (with hyprglass) |
| **Tools** | screenshot, record, OCR, Lens, translate, colour picker, clipboard, emoji, song recognition, on-screen keyboard · a developer converter · **Pomodoro / Stopwatch / Countdown** |
| **Notes** | quick notes |
| **Media** | player controls plus per-app output and input mixers |
| **PRs** | GitHub PR review queue; enable it in Settings ([how](after-install.md#5-features-that-need-setting-up)) |

The notch also hosts the **notification list** (<kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>N</kbd>), the
**session menu** and the pickers below.

## Session menu

<kbd>Super</kbd> + <kbd>Backspace</kbd> opens it in the notch. Actions run from harmless to
destructive, so a slip of the finger can't shut the machine down:

`Task Manager │ Lock · Sleep · Hibernate │ Logout · Firmware settings · Reboot │ Shutdown`

It opens on **Lock**. <kbd>←</kbd> / <kbd>→</kbd> move and stop at the ends (no wrapping round to
Shutdown), <kbd>Home</kbd> / <kbd>End</kbd> jump, <kbd>Enter</kbd> runs the action, <kbd>Esc</kbd>
closes. If a download or the package manager is running, session-ending actions show a warning.

## Cheatsheet

<kbd>Super</kbd> + <kbd>/</kbd> opens a floating window with two tabs (switch with <kbd>Ctrl</kbd> + <kbd>Tab</kbd>):

- **Keybinds**: read live from Hyprland, grouped into sections, related binds kept together and
  ordered by where the keys sit on the keyboard. Type to search.
- **Commands**: every alias, function, builtin and program in your shell. <kbd>Enter</kbd> copies,
  <kbd>Space</kbd> shows `tldr` / the alias expansion / the function body, <kbd>P</kbd> pins favourites.

## Search

<kbd>Alt</kbd> + <kbd>Space</kbd>. With the dynamic island in the bar, search (and every shortcut
below) opens in the notch, and <kbd>Super</kbd> + <kbd>Tab</kbd> opens the workspace overview on
its own. Without the island, search sits on top of the overview as in end4-pC.
Start with a prefix to switch mode:

| Prefix | Mode | | Prefix | Mode |
|---|---|---|---|---|
| `>` | apps | | `.` | symbols |
| `/` | actions | | `=` | calculator |
| `;` | clipboard | | `$` | run a shell command |
| `:` | emoji | | `?` | web search |
| `<` | keybinds | | | |

These are the defaults; change them in Settings → Search. Shortcuts straight into a mode:
<kbd>Super</kbd> + <kbd>V</kbd> clipboard, <kbd>Super</kbd> + <kbd>.</kbd> emoji,
<kbd>Alt</kbd> + <kbd>;</kbd> shell command. Give every mode its own prefix: when two share one,
only the first is reachable.

## Screenshots & recording

- <kbd>Print</kbd>: select a region. The capture is copied, saved (when a save folder is set) and
  shown in a **preview card** at the bottom-left for 5 seconds (hover to keep it):
  **Copy · Edit** (Gradia, Satty or Swappy) **· Folder · Delete**. Click the thumbnail to edit,
  middle-click to delete, or drag it into any app.
- <kbd>Alt</kbd> + <kbd>Print</kbd>: OCR the region to the clipboard ·
  <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>Print</kbd>: search it with Google Lens.
- <kbd>Super</kbd> + <kbd>R</kbd>: record a region · add <kbd>Shift</kbd> for the whole screen ·
  <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>R</kbd> for the screen with sound.

## Developer tools

| Tool | Keys | What it does |
|---|---|---|
| **PR reviews** | <kbd>Super</kbd> + <kbd>G</kbd> | your review queue by status (needs review, changes requested, awaiting merge…), with reminders and links to the PR and its note |
| **Docker** | <kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>D</kbd> | pick a container → logs, shell, start, stop, restart, remove; or a Compose project → up, down, restart, logs, ps. Podman works too |
| **tmux / SSH / file / snippet pickers** | <kbd>Super</kbd> + <kbd>T</kbd>; <kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>S</kbd> / <kbd>P</kbd> / <kbd>;</kbd> | jump to a tmux session, an SSH host, a file in the current repo, or expand a snippet |
| **Focus mode** | <kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>F</kbd> | keep-awake on, notifications silenced |
| **Dropdown terminal** | <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>Enter</kbd> | a terminal that slides down over everything |
| **Pin board** | <kbd>Super</kbd> + <kbd>Q</kbd> | a panel for things you want to keep at hand |

## Look & feel

- **Material You**: pick a wallpaper (<kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>W</kbd>) and its colours
  are applied to the shell, Hyprland borders, GTK, Qt/KDE apps, kitty, fuzzel, lazygit and more.
- **Screen shaders** (Quick → Shaders), including **anti-flashbang**, which tones down very bright screens.
- **Night light** <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>N</kbd> · **keep-awake**
  <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>I</kbd> ([also toggles settings](troubleshooting.md#supershifti-does-two-things))
  · **keyboard click sounds** <kbd>Super</kbd> + <kbd>K</kbd>.

## Two configs

<kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>F12</kbd> switches between archane and
end-4's original config (with its own `ii` shell), useful for comparing, or as an escape hatch if
something breaks.

Every bind, by section: **[Keybindings →](keybindings.md)**
