<div align="center">

<img src="docs/assets/archane_banner.png" height="48px" alt="archane"/>

###### _a layer on top of [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) + [end4-pC](https://github.com/pctrade/end4-pC)_

![Arch Linux](https://img.shields.io/badge/Arch_Linux-1E202B?style=for-the-badge&logo=archlinux&logoColor=8ad7eb)
![Hyprland](https://img.shields.io/badge/Hyprland-Lua_config-1E202B?style=for-the-badge&logo=hyprland&logoColor=86dbd7)
![Quickshell](https://img.shields.io/badge/Quickshell-QML-1E202B?style=for-the-badge&logo=qt&logoColor=86dbce)

</div>

## • overview •

<details open>
  <summary>What this is / isn't</summary>

- **Is**: my Hyprland desktop - a Quickshell shell with a notch / dynamic island, my Hyprland (Lua)
  config, my dotfiles, and one tool (`archane`) that installs, builds and updates all of it.
- **Is**: only *my changes*. end-4 and end4-pC are pinned to exact commits in `upstream.lock` and
  pulled in at install time, so I keep getting their fixes.
- **Isn't**: an Arch installer or a system setup script - drivers, partitions, zram etc. are on you.
  See the [Arch install guide](docs/arch-install.md).

</details>

<details open>
  <summary>Notable features</summary>

- **Notch + dynamic island** - the island hugs its content with the clock in the middle; music,
  Docker, modes and notifications live around it; timers get their own pills beside it.
  The notch expands into a dashboard (Home, AI, Quick settings, Tools, Notes, Media, PRs).
- **Floating cheatsheet** (<kbd>Super</kbd> + <kbd>/</kbd>) - live keybinds grouped by feature + a
  shell command palette.
- **Screenshots** with a preview card (Copy / Edit / Folder / Delete), OCR, Google Lens, recording.
- **Dev tools** - GitHub PR review tracker, Docker container picker, tmux / SSH / file / snippet pickers.
- **Material You** colours from your wallpaper, applied to the shell, GTK/Qt, kitty, …
- **QoL** - countdown / Pomodoro / stopwatch, keyboard click sounds, anti-flashbang, focus mode, AI chat.

More in **[Features](docs/features.md)**.

</details>

## • install •

On a working Arch install (see the [Arch install guide](docs/arch-install.md) if you're starting from scratch):

```bash
sudo pacman -S --needed git base-devel openssh
ssh-keygen -t ed25519 -C "<email>"   # the repo is private: add ~/.ssh/id_ed25519.pub to GitHub → Settings → SSH keys
git clone git@github.com:abhidahal/archane-shell.git ~/archane
~/archane/install.sh
```

(Step by step, including the SSH key: [Installation](docs/installation.md#before-you-start).)

Run it in a terminal; it asks before anything that needs `sudo`. When it's done, **log out and log in
with the regular "Hyprland" session** (not the UWSM one). Then work through the
**[after-install guide](docs/after-install.md)**.

What the installer does, step by step: **[Installation](docs/installation.md)**.

## • guides •

| | |
|---|---|
| 1. **[Minimal Arch install](docs/arch-install.md)** | from the live ISO to a booting system |
| 2. **[Installing archane](docs/installation.md)** | what `install.sh` does, what it asks, what to expect |
| 3. **[After install](docs/after-install.md)** | SSH keys, `gh`, git + delta, Atuin, plugins, personal bits |
| 4. **[Features](docs/features.md)** | the island, notch, cheatsheet, screenshots, timers, dev tools |
| 5. **[Keybindings](docs/keybindings.md)** | every bind (or just press <kbd>Super</kbd> + <kbd>/</kbd>) |
| 6. **[Maintaining & updating](docs/maintaining.md)** | how the layers work, editing, upstream updates, rollback |
| 7. **[Troubleshooting](docs/troubleshooting.md)** | known problems and their fixes |

## • the essentials •

| Keys | |
|---|---|
| <kbd>Super</kbd> + <kbd>/</kbd> | cheatsheet: every keybind + a command palette |
| <kbd>Alt</kbd> + <kbd>Space</kbd> | search / launcher |
| <kbd>Super</kbd> + <kbd>Esc</kbd> | notch dashboard |
| <kbd>Super</kbd> + <kbd>Backspace</kbd> | session menu (lock, sleep, logout, shutdown, …) |
| <kbd>Alt</kbd> + <kbd>Enter</kbd> | terminal (kitty + tmux) |
| <kbd>Print</kbd> | region screenshot |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>B</kbd> | restart the shell |
| <kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>F12</kbd> | switch to end-4's config and back |

## • how it's put together •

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
  hypr/                 my complete Hyprland config (Lua)        → ~/.config/hypr (symlink)
  dots/                 my other dotfiles                        → copied into $HOME
  docs/                 these guides
  bin/archane           install / build / sync / status
```

`~/.config/quickshell/archane` is **generated** by `archane build` - never edit it.
Details in **[Maintaining & updating](docs/maintaining.md)**.

## • credits •

- [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) - packages, installer, the illogical-impulse shell
- [pctrade/end4-pC](https://github.com/pctrade/end4-pC) - the shell base this builds on
- [Quickshell](https://quickshell.outfoxxed.me/) and [Hyprland](https://hyprland.org/)
- [acer-predator-turbo-and-rgb-keyboard-linux-module](https://github.com/JafarAkhondali/acer-predator-turbo-and-rgb-keyboard-linux-module) - Acer turbo / RGB driver
- Earlier archane versions: [archane](https://github.com/abhidahal/archane) (HyDE-based), archane-beta, archane-v2

## • secrets •

Never commit tokens. `~/.config/zsh/secrets.zsh` (untracked, mode 600) is sourced by `.zshrc`.
