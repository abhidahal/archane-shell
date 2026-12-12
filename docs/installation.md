# Installing archane

[← Arch install](arch-install.md) · [README](../README.md) · next: [After install →](after-install.md)

## What you need

- Arch Linux (or an Arch-based distro) with a **sudo user** and a working **internet** connection (see the [minimal Arch install](arch-install.md)).
- Several GB of free space and some time; end-4's package installation is the long part.
- `git` and `rsync` installed; the installer stops with "missing dependency" without them (installed in the next section).
- GitHub access over SSH, because the repo is private (next section).

## Before you start: an SSH key

```bash
sudo pacman -S --needed git base-devel openssh rsync
ssh-keygen -t ed25519 -C "<email>"     # press Enter for the default path; a passphrase is optional
cat ~/.ssh/id_ed25519.pub              # copy this line
```

On GitHub, open **Settings → SSH and GPG keys → New SSH key** (any browser will do, even your phone) and paste it. Then check:

```bash
ssh -T git@github.com                  # "Hi <user>! You've successfully authenticated…"
```

The same key works for pushing later; [After install](after-install.md#2-ssh-keys-git-and-github)
covers git identity and the GitHub CLI.

## Install

```bash
git clone git@github.com:abhidahal/archane-shell.git ~/archane
~/archane/install.sh
```

Run it **from a terminal** (a TTY is fine). Several steps ask yes/no questions and need `sudo`;
without a terminal they're skipped and print the command to run later.

## What happens

| Step | What it does | Notes |
|---|---|---|
| **1. end-4's installer** | runs end-4/dots-hyprland's `./setup install` at the pinned commit: packages, fonts, the shell's Python venv (`~/.local/state/quickshell/.venv`), and end-4's Hyprland config in `~/.config/hypr-end4` | its prompts are end-4's own |
| **2. Build the shell** | fetches end4-pC at the pinned commit, applies every patch in `quickshell/patches/`, copies `quickshell/overlay/` on top → `~/.config/quickshell/archane` | |
| **3. Dotfiles** | symlinks `dots/` into `$HOME`, so editing a config edits the repo; files that programs rewrite (wallpaper colours, KDE/Qt and app settings) are copied instead. Anything it replaces is backed up to `~/.local/state/archane/backup/dots-<date>/`. It then installs zsh and the tools its config uses (`starship zoxide atuin fzf eza bat duf yazi fd ripgrep nvm nodejs npm lazygit qrencode less`) and sets it up: oh-my-zsh, plugins, login shell | |
| **4. Hyprland → archane** | makes `~/.config/hypr` a symlink to `~/archane/hypr` and checks it with `Hyprland --verify-config` | also links `archane` into `~/.local/bin` |
| **5. Post-install** | the optional extras below; each one skips itself if it's already done | `archane post-install` re-runs them |

### Post-install extras

| Extra | What it does | Asks first |
|---|---|---|
| Neovim | installs `neovim` and clones the Neovim config into `~/.config/nvim` | no |
| tmux | clones the tmux plugin manager | no |
| npm tools | installs `pnpm yarn @antfu/ni` globally | yes |
| Acer Predator | builds the turbo-fan / RGB keyboard driver, **only on Acer Predator, Helios and Nitro** | yes |
| Feature packages | `tmux github-cli docker satty grim ffmpeg easyeffects obsidian docker-compose nwg-displays diffnav git-delta silicon worktrunk nwg-look reflector ufw firewalld firewall-config gnome-boxes lazydocker fastfetch lsof flatpak pacman-contrib btop mission-center`, plus `gradia zen-browser-bin localsend upscayl-bin bruno-bin ngrok nodejs-browser-sync beeper-bin` from the AUR (via yay or paru) | yes |
| Cloudflare WARP | installs `warp-cli` from the AUR, enables `warp-svc` and registers (accepts the terms). Left disconnected: turn on with `warp-cli connect` or Quick settings. Also the fix when GitHub downloads crawl | yes |
| gh-dash | `gh extension install dlvhdr/gh-dash`; needs `gh auth login` first, otherwise it prints the command to run later | no |
| Docker | enables `docker.service` and adds you to the `docker` group (this gives root-equivalent access to Docker) | yes |
| App theming | wallpaper colours in other apps: enables the `matugen-theme` + `hidden-frames` snippets in the Obsidian vault `~/Documents` (and registers it), sets Claude Code's theme to `custom:matugen`. lazygit and gh-dash need no setup | no |
| Glass effect | installs `hyprpm` and builds the **hyprglass** plugin. Needs a running Hyprland (from a TTY it prints the commands instead) | yes |
| Boot menu theme | the "Archane" GRUB theme: copies it to `/usr/share/grub/themes/Archane`, sets `GRUB_THEME`, `gfxterm`, remembers the last entry, regenerates `grub.cfg` (backups: `*.archane.bkp`). Skipped without GRUB. Re-run: `archane grub` | yes |
| Login screen | installs and enables GDM, **only if no display manager is enabled** (SDDM, LightDM, greetd... are left alone). Re-run: `archane gdm` | yes |
| Keyboard click sounds | builds the click player in `~/contained_apps/uv/wayclick`; the sound pack comes from `dots/`; offers the `input` group | only if something's missing |

## After it finishes

1. **Log out and log back in, choosing the "Hyprland" session**, not "Hyprland (UWSM)", which
   starts Hyprland under a session manager this setup isn't built for. From a TTY, run `start-hyprland`.
2. New groups (`docker`, `input`) only take effect after that fresh login.
3. Press <kbd>Super</kbd> + <kbd>/</kbd> for the keybinds and <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>W</kbd>
   to pick a wallpaper; the colours follow it.
4. Continue with **[After install →](after-install.md)**.

## Re-running parts of it

```bash
archane install --update     # refresh end-4's files (not its full installer), rebuild, relink
archane install --skip-end4  # everything except end-4's installer
archane build                # rebuild just the shell
archane dots install         # link dots/ again (backs up what it replaces)
archane post-install         # just the extras
archane status               # what's pinned, built and active
```

If the installer stops partway (a failed package, a lost connection), fix the cause and run
`~/archane/install.sh` again (or `--skip-end4` if end-4's part already completed). To get back to a stock
setup at any point, switch to end-4's config with <kbd>Ctrl</kbd> + <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>F12</kbd>
(or `archane hypr toggle`).

Something not working? → **[Troubleshooting](troubleshooting.md)**
