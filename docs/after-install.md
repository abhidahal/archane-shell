# After install

[← Installing archane](installation.md) · [README](../README.md) · next: [Features →](features.md)

Accounts, keys and preferences: personal setup the installer deliberately leaves to you. Pick
what you need.

1. [Wi-Fi](#1-wi-fi)
2. [SSH keys, git and GitHub](#2-ssh-keys-git-and-github)
3. [git + delta](#3-git--delta)
4. [Atuin](#4-atuin-shell-history-sync)
5. [Features that need setting up](#5-features-that-need-setting-up)
6. [Hyprland plugins](#6-hyprland-plugins-optional)
7. [Acer Predator / Helios / Nitro](#7-acer-predator--helios--nitro)
8. [Odds and ends](#8-odds-and-ends)

## 1. Wi-Fi

Use the Quick settings tile (<kbd>Super</kbd> + <kbd>S</kbd> → Wi-Fi), or a terminal:

```bash
nmcli radio wifi on
nmcli device wifi list
nmcli device wifi connect "SSID_NAME" password "PASSWORD"
```

## 2. SSH keys, git and GitHub

If you made a key while [installing](installation.md#before-you-start-an-ssh-key), skip to the git identity.

```bash
ssh-keygen -t ed25519 -C "<email>"
eval "$(ssh-agent -s)" && ssh-add ~/.ssh/id_ed25519
wl-copy < ~/.ssh/id_ed25519.pub              # paste it into GitHub → Settings → SSH and GPG keys
chmod 600 ~/.ssh/id_ed25519                  # only if ssh complains about permissions

git config --global user.name "Your Name"
git config --global user.email "you@example.com"
git config --global init.defaultBranch main

gh auth login --web -h github.com            # GitHub CLI, needed for the PR reviews tab
gh extension install dlvhdr/gh-dash          # PR dashboard (tmux prefix + p); the installer does this if you were already logged in
```

## 3. git + delta

`delta` is already installed. To use it for `git diff`, `log` and `show`, add this to `~/.gitconfig`:

```ini
[core]
    pager = delta
[interactive]
    diffFilter = delta --color-only
[delta]
    navigate = true      # n / N jump between files
    side-by-side = true
    dark = true
[merge]
    conflictstyle = diff3
[diff]
    colorMoved = default
```

## 4. Atuin (shell history sync)

zsh already loads Atuin. To sync your history between machines:

```bash
atuin register -u <username> -e <email>      # once, on the first machine
atuin login -u <username>                    # on every other machine
atuin sync
```

## 5. Features that need setting up

| Feature | What to do |
|---|---|
| **PR reviews** (notch PRs tab, <kbd>Super</kbd> + <kbd>G</kbd>) | run `gh auth login`, then Settings (<kbd>Super</kbd> + <kbd>I</kbd>) → Services → **PR reviews (GitHub)** → enable |
| **Screenshot folder** | Settings → Services → screenshot save path, e.g. `~/Pictures/Screenshots`. Empty means clipboard only |
| **AI chat** (<kbd>Super</kbd> + <kbd>A</kbd>) | choose a provider and add its API key in the AI panel or Settings |
| **AI summary of selected text** (<kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>Alt</kbd> + right-click) | runs locally through Ollama: `sudo pacman -S ollama && sudo systemctl enable --now ollama && ollama pull llama3.2` |
| **Keyboard click sounds** (<kbd>Super</kbd> + <kbd>K</kbd>) | works out of the box. To change the sounds, replace the `.wav` files and `config.json` in `~/.config/wayclick/audio_pack_1` |
| **Docker picker** (<kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>D</kbd>) | works after the first re-login (the `docker` group) |
| **Wallpaper and colours** | <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>W</kbd>; the whole theme follows the wallpaper |
| **Monitors** | arrange them with `nwg-displays`; it writes `~/.config/hypr/monitors.conf`, which the config loads |
| **Your own keybinds and settings** | `~/.config/hypr/custom/*.lua`, loaded after the defaults and never overwritten by updates |

## 6. Hyprland plugins (optional)

The config loads [hyprpm](https://wiki.hypr.land/Plugins/Using-Plugins/) plugins at startup and
configures **hyprglass** (frosted-glass blur) when it's installed: its tint follows the wallpaper colours, and
Quick settings gets a **Glass effect** tile to switch it off and on. Everything works without it.
`archane post-install` sets hyprglass up when it runs inside Hyprland; from a TTY it prints the commands.

```bash
hyprpm update                 # builds headers for your Hyprland version (asks for sudo)
hyprpm add <plugin repo URL>  # e.g. the official ones: https://github.com/hyprwm/hyprland-plugins
hyprpm enable <plugin name>
hyprpm list
```

Run `hyprpm update` again after every Hyprland update.

## 7. Acer Predator / Helios / Nitro

On these laptops the installer offers the turbo-fan / RGB keyboard driver. Control the lighting
with `facer_rgb --help`; the driver's own documentation is in `~/.config/acerSense/README.md`.

## 8. Odds and ends

```bash
sudo timedatectl set-ntp true   # keep the clock in sync
bat cache --build               # after adding bat themes
```

The first time you use tmux, press <kbd>prefix</kbd> + <kbd>I</kbd> to install its plugins.

Next: **[Features →](features.md)** · Problems: **[Troubleshooting](troubleshooting.md)**
