# Installing archane

[← Arch install](arch-install.md) · [README](../README.md) · next: [After install →](after-install.md)

## Before you start

- A working Arch install with a sudo user and internet ([guide](arch-install.md)).
- The repo is private, so this machine needs an SSH key that GitHub knows:

  ```bash
  sudo pacman -S --needed git base-devel openssh
  ssh-keygen -t ed25519 -C "<email>"          # Enter for the default path; a passphrase is optional
  cat ~/.ssh/id_ed25519.pub                   # copy this line
  ```

  Add it on GitHub → **Settings → SSH and GPG keys → New SSH key** (from any browser, e.g. your
  phone), then check the connection:

  ```bash
  ssh -T git@github.com                       # "Hi <user>! You've successfully authenticated…"
  ```

  (The same key works for pushing later - more in [After install](after-install.md#2-ssh-keys-git-and-github).)

## Install

```bash
git clone git@github.com:abhidahal/archane-shell.git ~/archane
~/archane/install.sh
```

Run it **from a terminal** (TTY is fine) - several steps ask yes/no questions and need `sudo`.
Without a terminal those steps are skipped and print the command to run later.

## What it does

| Step | What happens | Notes |
|---|---|---|
| **1. end-4's installer** | runs end-4/dots-hyprland's `./setup install` at the pinned commit: packages, fonts, the shell's Python venv (`~/.local/state/quickshell/.venv`), end-4's Hyprland config → `~/.config/hypr-end4` | the prompts here are end-4's own; answer them |
| **2. build the shell** | downloads end4-pC at the pinned commit, applies every patch in `quickshell/patches/`, copies `quickshell/overlay/` over it → `~/.config/quickshell/archane` | |
| **3. dotfiles** | copies `dots/` into `$HOME`; anything it replaces is backed up to `~/.local/state/archane/backup/dots-<date>/` | then sets up zsh: oh-my-zsh, plugins, login shell |
| **4. Hyprland → archane** | `~/.config/hypr` becomes a symlink to `~/archane/hypr`, checked with `Hyprland --verify-config` | `archane` is also linked into `~/.local/bin` |
| **5. post-install** | each step skips what's already done (see below) | `archane post-install` re-runs just this part |

### Post-install steps

| Step | Does | Asks? |
|---|---|---|
| Neovim | clones the Neovim config into `~/.config/nvim` | — |
| tmux | clones the tmux plugin manager (then: prefix + <kbd>I</kbd> inside tmux) | — |
| npm tools | `pnpm yarn @antfu/ni` globally | yes |
| Acer Predator | builds the turbo/RGB driver - **only on Acer Predator / Helios / Nitro** | yes |
| feature packages | `tmux github-cli docker satty grim ffmpeg easyeffects`, AUR: `gradia zen-browser-bin` (with yay/paru) | yes |
| Docker | enables `docker.service`, adds you to the `docker` group (root-equivalent access to Docker) | yes |
| keyboard click sounds | builds the click player in `~/contained_apps/uv/wayclick` (sound pack from `dots/`); offers the `input` group | yes, if anything's missing |

## When it's done

1. **Log out, then log in with the "Hyprland" session** - not the UWSM one. (On a TTY: just run `start-hyprland`.)
2. Group changes (`docker`, `input`) only apply after this new login.
3. Press <kbd>Super</kbd> + <kbd>/</kbd> for the keybinds, and pick a wallpaper (the colours follow it).
4. Continue with **[After install →](after-install.md)**.

## Re-running and partial installs

```bash
archane install --update     # refresh end-4's files (no full end-4 installer) + rebuild + relink
archane install --skip-end4  # everything except end-4's installer
archane build                # just rebuild the shell
archane dots install         # just copy dots/ again (backs up what it replaces)
archane post-install         # just the post-install steps
archane status               # what's pinned, built and active
```

Switch to end-4's plain config at any time with <kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>F12</kbd>
(or `archane hypr toggle`), and back the same way.

Something wrong after install? → [Troubleshooting](troubleshooting.md)
