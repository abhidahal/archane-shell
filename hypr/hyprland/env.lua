local home_dir = os.getenv("HOME")

-- Wayland
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Applications
local xdg_data_dirs_old = os.getenv("XDG_DATA_DIRS") or ""
hl.env("XDG_DATA_DIRS", home_dir .. "/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:/usr/local/share:/usr/share:" .. xdg_data_dirs_old)

-- ~/.local/bin holds user-installed binaries (AppImages, pipx/cargo shims).
-- Hyprland inherits PATH from the session, not from the interactive zsh
-- config that normally adds it, so exec'd keybinds could not resolve them.
-- Guarded because `env` also setenv()s in Hyprland itself - without the check
-- each config reload would prepend another copy. Takes effect for processes
-- spawned after the next Hyprland restart.
local user_bin = home_dir .. "/.local/bin"
local path_old = os.getenv("PATH") or ""
if not string.find(path_old, user_bin, 1, true) then
	hl.env("PATH", user_bin .. ":" .. path_old)
end

-- Themes
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("XDG_MENU_PREFIX", "plasma-")

-- Python virtual environment for the shell's scripts (wallpaper colours,
-- Material You palette, etc.). The shell (end4-pC base) reads
-- ILLOGICAL_IMPULSE_VIRTUAL_ENV; without it the colour generator wrote an empty
-- material_colors.scss and kitty/terminal themes kept their $placeholders.
-- ARCHANE_VIRTUAL_ENV is the old archane name, kept for older scripts.
hl.env("ILLOGICAL_IMPULSE_VIRTUAL_ENV", home_dir .. "/.local/state/quickshell/.venv")
hl.env("ARCHANE_VIRTUAL_ENV", home_dir .. "/.local/state/quickshell/.venv")

-- Preferred applications. Simple binary names so `$TERMINAL` etc. remain usable
-- in normal shell contexts (xdg-open, custom scripts, xdg-terminal-exec) without
-- needing eval. Summon-or-launch behaviour lives in scripts/summon_or_launch.sh
-- and is invoked from keybinds.lua. Override any of these in
-- ~/.config/hypr/custom/env.lua.
hl.env("TERMINAL", "kitty")
hl.env("BROWSER", "zen-browser")
hl.env("TERMINALCODE", "nvim")

-- iCloud PWA site id (consumed by the "Launch iCloud PWA" keybind).
hl.env("ICLOUDPWA", "01KQ2SQ6QC6GZ6B00TPNSJA9KB")
