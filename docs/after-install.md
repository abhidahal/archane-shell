# After install

[← Installing archane](installation.md) · [README](../README.md) · next: [Features →](features.md)

Personal setup the installer deliberately doesn't do - accounts, keys, preferences. Do what you need.

## 1. Wi-Fi

The quick-settings tile (<kbd>Super</kbd> + <kbd>S</kbd> → Wi-Fi) works, or from a terminal:

```bash
nmcli radio wifi on
nmcli device wifi list
nmcli device wifi connect "SSID_NAME" password "PASSWORD"
```

## 2. SSH keys, git and GitHub

```bash
ssh-keygen -t ed25519 -C "<email>"
eval "$(ssh-agent -s)" && ssh-add ~/.ssh/id_ed25519
wl-copy < ~/.ssh/id_ed25519.pub              # paste into GitHub → Settings → SSH keys
chmod 600 ~/.ssh/id_ed25519                  # if ssh complains about permissions

git config --global user.name "Your Name"
git config --global user.email "you@example.com"
git config --global init.defaultBranch main

gh auth login --web -h github.com            # needed for the PR reviews tab
```

## 3. git + delta

`delta` is installed; to use it for `git diff` / `log` / `show`, add to `~/.gitconfig`:

```ini
[core]
    pager = delta
[interactive]
    diffFilter = delta --color-only
[delta]
    navigate = true      # n / N jump between diff sections
    side-by-side = true
    dark = true
[merge]
    conflictstyle = diff3
[diff]
    colorMoved = default
```

## 4. Atuin (shell history sync)

The zsh config already loads Atuin. To sync history across machines:

```bash
atuin register -u <username> -e <email>      # first machine
atuin login -u <username>                    # every other machine
atuin sync
```

## 5. archane features that need you

| Feature | Setup |
|---|---|
| **PR reviews** (notch PRs tab, <kbd>Super</kbd> + <kbd>G</kbd>) | `gh auth login`, then Settings (<kbd>Super</kbd> + <kbd>I</kbd>) → Services → **PR reviews (GitHub)** → enable |
| **Screenshot folder** | Settings → Services → screenshot save path (empty = clipboard only). e.g. `~/Pictures/Screenshots` |
| **AI chat** (<kbd>Super</kbd> + <kbd>A</kbd>) | pick a provider and add its API key in the AI panel / Settings |
| **AI summary of selected text** (<kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>Alt</kbd> + right-click) | runs locally via Ollama: `sudo pacman -S ollama && systemctl enable --now ollama && ollama pull llama3.2` |
| **Keyboard click sounds** (<kbd>Super</kbd> + <kbd>K</kbd>) | ready after install. Swap the sounds by replacing the `.wav` files / `config.json` in `~/.config/wayclick/audio_pack_1` |
| **Docker picker** (<kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>D</kbd>) | ready after install + a re-login (docker group) |
| **Wallpaper & colours** | <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>W</kbd> - the whole theme follows the wallpaper |
| **Monitors** | `nwg-displays` writes `~/.config/hypr/monitors.conf`, which the config loads |
| **Own keybinds / settings** | `~/.config/hypr/custom/*.lua` - loaded after the defaults, survive updates |

## 6. Hyprland plugins (optional)

The config loads [hyprpm](https://wiki.hypr.land/Plugins/Using-Plugins/) plugins at startup
(`hyprpm reload`) and configures **hyprglass** (glass blur) *if* it's installed - without it
everything still works.

```bash
hyprpm update                 # builds headers for your Hyprland version (asks for sudo)
hyprpm add <plugin repo URL>  # e.g. hyprland-plugins: https://github.com/hyprwm/hyprland-plugins
hyprpm enable <plugin>
hyprpm list
```

Re-run `hyprpm update` after every Hyprland update.

## 7. Acer Predator / Helios / Nitro

The installer offers the turbo-fan / RGB keyboard driver automatically on these laptops. RGB
control: `facer_rgb --help`. Driver docs: `~/.config/acerSense/README.md`.

## 8. Small things

```bash
sudo timedatectl set-ntp true   # keep the clock synced
bat cache --build               # after adding bat themes
```

Inside tmux, press <kbd>prefix</kbd> + <kbd>I</kbd> once to install the tmux plugins.

Next: **[Features →](features.md)** · problems: [Troubleshooting](troubleshooting.md)
