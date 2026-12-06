-- archane: loaded by end-4's hyprland.lua right after hyprland/env.lua and
-- before every other default, so the archane runtime is set up first.
require("custom.archane.cheat") -- hl.cheat.* DSL used by the owned keybinds.lua

local home_dir = os.getenv("HOME")

-- ~/.local/bin for exec'd keybinds (Hyprland inherits PATH from the session,
-- not from the interactive shell). Guarded so reloads don't keep prepending.
local user_bin = home_dir .. "/.local/bin"
local path_old = os.getenv("PATH") or ""
if not string.find(path_old, user_bin, 1, true) then
	hl.env("PATH", user_bin .. ":" .. path_old)
end

-- Preferred applications (plain binary names so $TERMINAL etc. work in scripts).
-- Summon-or-launch behaviour lives in custom/scripts/summon_or_launch.sh.
hl.env("TERMINAL", "kitty")
hl.env("BROWSER", "zen-browser")
hl.env("TERMINALCODE", "nvim")

-- iCloud PWA site id (consumed by the "Launch iCloud PWA" keybind).
hl.env("ICLOUDPWA", "01KQ2SQ6QC6GZ6B00TPNSJA9KB")

-- Same venv end-4 creates; kept for archane scripts that read this name.
hl.env("ARCHANE_VIRTUAL_ENV", home_dir .. "/.local/state/quickshell/.venv")
