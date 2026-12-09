# Keybindings

[← Features](features.md) · [README](../README.md) · next: [Maintaining & updating →](maintaining.md)

> [!TIP]
> <kbd>Super</kbd> + <kbd>/</kbd> opens the same list as a searchable cheatsheet, always up to date with your config.

Generated from the live Hyprland binds (`hyprctl binds -j`) and `hypr/hyprland/keybinds.lua`. Your own binds go in
`hypr/custom/keybinds.lua` - give them a `"Category: Name"` description and they show up in the cheatsheet too.

## Shell

| Keys | Action |
| :--- | :--- |
| <kbd>Alt</kbd> + <kbd>Space</kbd> | Toggle search |
| <kbd>Super</kbd> + <kbd>Tab</kbd> | Toggle workspace overview |
| <kbd>Alt</kbd> + <kbd>;</kbd> | Toggle shell command |
| <kbd>Super</kbd> + <kbd>V</kbd> | Clipboard history >> clipboard |
| <kbd>Super</kbd> + <kbd>.</kbd> | Copy an emoji |

## Panels

| Keys | Action |
| :--- | :--- |
| <kbd>Super</kbd> + <kbd>/</kbd> | Toggle cheatsheet |
| <kbd>Super</kbd> + <kbd>A</kbd> | Toggle AI chat |
| <kbd>Super</kbd> + <kbd>Q</kbd> | Toggle Pin Board |
| <kbd>Super</kbd> + <kbd>M</kbd> | Toggle media tab |
| <kbd>Super</kbd> + <kbd>S</kbd> | Toggle quick settings |
| <kbd>Super</kbd> + <kbd>D</kbd> | Toggle tools |
| <kbd>Super</kbd> + <kbd>N</kbd> | Toggle notes |
| <kbd>Super</kbd> + <kbd>B</kbd> | Toggle notch visibility |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>B</kbd> | Restart widgets |
| <kbd>Super</kbd> + <kbd>Esc</kbd> | Toggle notch dashboard |
| <kbd>Super</kbd> + <kbd>Backspace</kbd> | Toggle session menu |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>/</kbd> | Launch welcome app |

## Utilities

| Keys | Action |
| :--- | :--- |
| <kbd>Print</kbd> | Screenshot region |
| <kbd>Alt</kbd> + <kbd>Print</kbd> | OCR Character recognition |
| <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>Print</kbd> | Google Lens |
| <kbd>Super</kbd> + <kbd>R</kbd> | Record region (no sound) |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>R</kbd> | Record screen (no sound) |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>R</kbd> | Record screen (with sound) |
| <kbd>Super</kbd> + <kbd>K</kbd> | Toggle keyboard sound |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>K</kbd> | Toggle on-screen keyboard |
| <kbd>Super</kbd> + <kbd>C</kbd> | Color picker |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>I</kbd> | Toggle Idle Inhibitor |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>T</kbd> | Translate screen content |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>Right click</kbd> | Generate AI summary for selected text |
| <kbd>Super</kbd> + <kbd>Print</kbd> | Screenshot Screen and Save File |

## Workspace

| Keys | Action |
| :--- | :--- |
| <kbd>Alt</kbd> + <kbd>O</kbd> | Toggle scratchpad |
| <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>O</kbd> | Send to scratchpad |
| <kbd>Alt</kbd> + <kbd>1…0</kbd> | Focus workspace |
| <kbd>Super</kbd> + <kbd>←/→</kbd> | Focus available monitor left/right |
| <kbd>Super</kbd> + <kbd>`</kbd> | Last workspace |
| <kbd>Super</kbd> + <kbd>Scroll ↑/↓</kbd> | Focus workspace left/right |

## Window

| Keys | Action |
| :--- | :--- |
| <kbd>Super</kbd> + <kbd>Left click</kbd> | Move |
| <kbd>Super</kbd> + <kbd>Right click</kbd> | Resize |
| <kbd>Alt</kbd> + <kbd>Tab</kbd> | Last Active Window |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>Q</kbd> | Forcefully zap a window |
| <kbd>Alt</kbd> + <kbd>←/↑/→/↓</kbd> | Resize active window |
| <kbd>Alt</kbd> + <kbd>H/J/K/L</kbd> | Focus in direction |
| <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>H/J/K/L</kbd> | Move active window |
| <kbd>Alt</kbd> + <kbd>H/J/K/L</kbd> | Focus in direction |
| <kbd>Alt</kbd> + <kbd>F4/Backspace</kbd> | Close window |

## Window Movement

| Keys | Action |
| :--- | :--- |
| <kbd>Alt</kbd> + <kbd>Ctrl</kbd> + <kbd>1…0</kbd> | Send to workspace silent |
| <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>1…0</kbd> | Send to workspace |
| <kbd>Alt</kbd> + <kbd>Ctrl</kbd> + <kbd>Scroll ↑/↓</kbd> | Send to workspace silent left/right |
| <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>Scroll ↑/↓</kbd> | Send to workspace left/right |
| <kbd>Alt</kbd> + <kbd>Page_↑/↓</kbd> | Change workspace collection left/right |

## Window Modes

| Keys | Action |
| :--- | :--- |
| <kbd>Super</kbd> + <kbd>W</kbd> | Float/Tile |
| <kbd>Super</kbd> + <kbd>P</kbd> | Pin |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>P</kbd> | Toggle Pseudo |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>F</kbd> | Maximize |
| <kbd>Super</kbd> + <kbd>F</kbd> | Fullscreen |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>F</kbd> | Fullscreen spoof |
| <kbd>Super</kbd> + <kbd>\</kbd> | Resize active window to 1200x640 |
| <kbd>Super</kbd> + <kbd>;</kbd> | Toggle Opacity for active window |
| <kbd>Super</kbd> + <kbd>'</kbd> | Toggle Per-Window Blur for active window |

## Session

| Keys | Action |
| :--- | :--- |
| <kbd>Super</kbd> + <kbd>L</kbd> | Lock |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>L</kbd> | Suspend system |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>Backspace</kbd> | Power off |

## Virtual machines

| Keys | Action |
| :--- | :--- |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>F1</kbd> | Enter virtual machine mode |

## Screen

| Keys | Action |
| :--- | :--- |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>W</kbd> | Toggle wallpaper selector |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>W</kbd> | Select random wallpaper |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>N</kbd> | Toggle night light |
| <kbd>Super</kbd> + <kbd>+/-</kbd> | Zoom in/out |
| <kbd>Brightness</kbd> + <kbd>+/-</kbd> | Brightness up/down |

## Media

| Keys | Action |
| :--- | :--- |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>M</kbd> | Toggle microphone mute |
| <kbd>⏮/⏭</kbd> | Previous/Next track |
| <kbd>▶/⏸</kbd> | Play/pause |
| <kbd>Volume</kbd> + <kbd>+/-</kbd> | Increase/Decrease output volume |

## Apps

| Keys | Action |
| :--- | :--- |
| <kbd>Alt</kbd> + <kbd>X</kbd> | Note App (special workspace toggle) |
| <kbd>Alt</kbd> + <kbd>M</kbd> | Messaging Hub |
| <kbd>Super</kbd> + <kbd>I</kbd> | Settings app |
| <kbd>Super</kbd> + <kbd>E</kbd> | File manager |
| <kbd>Super</kbd> + <kbd>T</kbd> | Todo Manager |
| <kbd>Alt</kbd> + <kbd>B</kbd> | Browser |
| <kbd>Alt</kbd> + <kbd>C</kbd> | Code editor |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>V</kbd> | Volume mixer |
| <kbd>Alt</kbd> + <kbd>Enter</kbd> | Terminal |
| <kbd>Alt</kbd> + <kbd>N</kbd> | Huly |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>X</kbd> | Launch iCloud PWA |
| <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>Esc</kbd> | Task manager |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>Shift</kbd> + <kbd>W</kbd> | Office software |

## User

| Keys | Action |
| :--- | :--- |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>/</kbd> | Edit shell config |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>/</kbd> | Edit extra keybinds |

## Productivity

| Keys | Action |
| :--- | :--- |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>F</kbd> | Toggle focus mode |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>T</kbd> | Tmux session/window picker |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>S</kbd> | SSH host picker |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>P</kbd> | Fuzzy file picker (git repo, or ~ fallback) |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>D</kbd> | Docker/Podman container picker |
| <kbd>Super</kbd> + <kbd>G</kbd> | Toggle GitHub PR reviews |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>N</kbd> | Toggle notification list |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>;</kbd> | Snippet expander |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>Enter</kbd> | Dropdown terminal |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>F12</kbd> | Switch to end-4 Hyprland config |

## Other

| Keys | Action |
| :--- | :--- |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>I</kbd> | Toggle settings |

<kbd>1…0</kbd> means any number key; workspace numbers are relative to the current group of 10.

See [Troubleshooting](troubleshooting.md#known-conflict) for the one known double-bind.
