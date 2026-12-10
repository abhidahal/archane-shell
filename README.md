<div align="center">

<img src="docs/assets/archane_banner.png" height="48px" alt="archane"/>

###### _a Hyprland desktop built on [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) + [end4-pC](https://github.com/pctrade/end4-pC)_

![Arch Linux](https://img.shields.io/badge/Arch_Linux-1E202B?style=for-the-badge&logo=archlinux&logoColor=8ad7eb)
![Hyprland](https://img.shields.io/badge/Hyprland-Lua_config-1E202B?style=for-the-badge&logo=hyprland&logoColor=86dbd7)
![Quickshell](https://img.shields.io/badge/Quickshell-QML-1E202B?style=for-the-badge&logo=qt&logoColor=86dbce)

**[Install](#-install-)** · **[Guides](#-guides-)** · **[Keybindings](docs/keybindings.md)** · **[Troubleshooting](docs/troubleshooting.md)**

</div>

## • what it is •

archane is a complete Hyprland desktop for Arch Linux: a Quickshell shell with a notch and dynamic
island, a Lua Hyprland config, a set of dotfiles, and one command, `archane`, that installs,
builds and updates all of it.

The repo holds **only the changes**. end-4/dots-hyprland (packages, installer) and end4-pC (the
shell base) are pinned to exact commits in `upstream.lock` and fetched at install time, so their
fixes keep flowing in while the customisations stay small and reviewable.

It is **not** an Arch installer: partitions, drivers and the base system are up to you. The
[Arch install guide](docs/arch-install.md) covers a minimal setup.

## • highlights •

- **Notch + dynamic island**: the island wraps whatever is active (music, Docker, modes,
  notifications) around a centred clock; timers get their own pills beside it. The notch expands
  into a dashboard: Home, AI, Quick settings, Tools, Notes, Media, PRs.
- **Cheatsheet** (<kbd>Super</kbd> + <kbd>/</kbd>): every keybind, grouped and searchable, plus a
  palette of every command in your shell.
- **Screenshots** with a preview card (Copy · Edit · Folder · Delete), OCR, Google Lens and recording.
- **Developer tools**: GitHub PR review tracker, Docker container picker, tmux / SSH / file /
  snippet pickers, focus mode.
- **Material You**: the whole desktop (shell, GTK, Qt, kitty, …) takes its colours from the wallpaper.
- **Small comforts**: Pomodoro / countdown / stopwatch, keyboard click sounds, anti-flashbang,
  night light, AI chat.

Tour: **[Features](docs/features.md)**.

## • install •

On a working Arch system with a sudo user (new machine? start with the [Arch install guide](docs/arch-install.md)):

```bash
sudo pacman -S --needed git base-devel openssh rsync
ssh-keygen -t ed25519 -C "<email>"     # then add ~/.ssh/id_ed25519.pub to GitHub → Settings → SSH keys
git clone git@github.com:abhidahal/archane-shell.git ~/archane
~/archane/install.sh
```

Run the installer from a terminal; it asks before anything that needs `sudo`. When it finishes,
**log out and log back in with the "Hyprland" session** (not "Hyprland (UWSM)").

**[Installing archane](docs/installation.md)** explains every step, and **[After install](docs/after-install.md)**
covers accounts and personal settings.

## • first five minutes •

| Keys | |
|---|---|
| <kbd>Super</kbd> + <kbd>/</kbd> | cheatsheet: every keybind and a command palette |
| <kbd>Alt</kbd> + <kbd>Space</kbd> | search and app launcher |
| <kbd>Alt</kbd> + <kbd>Enter</kbd> | terminal (kitty, inside tmux) |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>W</kbd> | pick a wallpaper (the colours follow) |
| <kbd>Super</kbd> + <kbd>Esc</kbd> | notch dashboard |
| <kbd>Super</kbd> + <kbd>Backspace</kbd> | session menu: lock, sleep, logout, shutdown… |
| <kbd>Print</kbd> | region screenshot |
| <kbd>Super</kbd> + <kbd>I</kbd> | settings |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>B</kbd> | restart the shell |
| <kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>F12</kbd> | switch to end-4's original config and back |

## • guides •

| Guide | What's in it |
|---|---|
| 1. **[Minimal Arch install](docs/arch-install.md)** | from the live ISO to a booting system |
| 2. **[Installing archane](docs/installation.md)** | prerequisites, what `install.sh` does, what it asks |
| 3. **[After install](docs/after-install.md)** | SSH and git, GitHub CLI, delta, Atuin, plugins, personal settings |
| 4. **[Features](docs/features.md)** | the island, notch, cheatsheet, screenshots, timers, developer tools |
| 5. **[Keybindings](docs/keybindings.md)** | every bind, by section |
| 6. **[Maintaining & updating](docs/maintaining.md)** | how it's built, making changes, upstream updates, rollback |
| 7. **[Troubleshooting](docs/troubleshooting.md)** | symptoms, causes and fixes |

## • how it fits together •

```
end-4/dots-hyprland   packages, Python env, end-4's own Hyprland config + "ii" shell
        │             (used for packages, and kept as a fallback config)
        ▼
pctrade/end4-pC       the Quickshell shell base
        │
        ▼
archane (this repo)
  quickshell/patches/   edits to end4-pC's own files, one patch per change ┐
  quickshell/overlay/   new files end4-pC doesn't have                      ┘→ ~/.config/quickshell/archane
  hypr/                 the Hyprland config (Lua)                           → ~/.config/hypr (symlink)
  dots/                 other dotfiles                                      → symlinked into $HOME
  docs/                 these guides
  bin/archane           install · build · sync · status
```

`~/.config/quickshell/archane` is **generated** by `archane build`. Edit the patches or the overlay,
never the output. See **[Maintaining & updating](docs/maintaining.md)**.

## • credits •

- [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland): packages, installer and the illogical-impulse shell
- [pctrade/end4-pC](https://github.com/pctrade/end4-pC): the shell base archane builds on
- [Quickshell](https://quickshell.outfoxxed.me/) and [Hyprland](https://hyprland.org/)
- [acer-predator-turbo-and-rgb-keyboard-linux-module](https://github.com/JafarAkhondali/acer-predator-turbo-and-rgb-keyboard-linux-module): Acer turbo / RGB driver
- Earlier versions: [archane](https://github.com/abhidahal/archane) (HyDE-based), archane-beta, archane-v2

> [!CAUTION]
> Never commit tokens or keys. Put them in `~/.config/zsh/secrets.zsh` (untracked, mode 600),
> which `.zshrc` sources.
