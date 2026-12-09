-- See https://wiki.hyprland.org/Configuring/Binds/
--
-- Cheatsheet DSL (from hyprland.lib):
--   hl.cheat.section("Category", "material_icon_name")
--   hl.cheat.bind("MODS + KEY", <action>, "Action name", [opts])
--   hl.cheat.hide("MODS + KEY", <action>, [opts])   -- hidden from cheatsheet
--   hl.cheat.column_break()                            -- next section → new column
--
-- section() sets the current category for subsequent bind() calls and registers
-- the (optional) Material Symbol icon in ~/.config/hypr/cheat_categories.json,
-- which the Quickshell cheatsheet reads to render the header icon. Icon names
-- come from https://fonts.google.com/icons.

local hyprScripts = "$HOME/.config/hypr/hyprland/scripts"

-- ═══════════════════════════════════════════════════════════════════════════
-- User
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.column_break()
hl.cheat.section("User", "person")

hl.cheat.bind(
	"CTRL + SUPER + Slash",
	hl.dsp.exec_cmd(
		"tmux has-session -t Base 2>/dev/null && tmux new-window -t Base nvim ~/.config/archane-config/config.json || tmux new-session -d -s Base nvim ~/.config/archane-config/config.json"
	),
	"Edit shell config"
)
hl.cheat.bind(
	"CTRL + SUPER + ALT + Slash",
	hl.dsp.exec_cmd(
		"tmux has-session -t Base 2>/dev/null && tmux new-window -t Base nvim ~/.config/hypr/custom/keybinds.lua || tmux new-session -d -s Base nvim ~/.config/hypr/custom/keybinds.lua"
	),
	"Edit extra keybinds"
)

-- Fork intentionally leaves the following commented out (defaults come from the main keybinds.lua):
-- hl.cheat.bind("SUPER + Return", hl.dsp.exec_cmd(hyprScripts .. "/launch_first_available.sh \"${TERMINAL}\" ..."), "Terminal")
-- hl.cheat.bind("SUPER + T", hl.dsp.exec_cmd(hyprScripts .. "/launch_first_available.sh ..."), "Todo Manager")
-- hl.cheat.hide("CTRL + ALT + T",              hl.dsp.exec_cmd(hyprScripts .. "/launch_first_available.sh ..."))
-- hl.cheat.bind("SUPER + E", hl.dsp.exec_cmd(hyprScripts .. "/launch_first_available.sh \"dolphin\" ..."), "File manager")

-- Add your own binds below.
--   • Call hl.cheat.section("<Name>", "<icon>") to open a new visible group.
--   • Use hl.cheat.bind("<chord>", <action>, "<label>", [opts]) for user-facing binds.
--   • Use hl.cheat.hide("<chord>", <action>, [opts]) for fallback / helper binds.
--   • Use hl.cheat.show("<mods>", "<key>", "<label>") for cheatsheet-only rows
--     that summarize a group of hl.cheat.hide binds (e.g. "SUPER", "+/-", "Zoom in/out").
-- For numeric/direction range loops, register the group summary once with
-- hl.cheat.show and mark every real key as hl.cheat.hide so the cheatsheet
-- shows a single tidy row instead of ten near-duplicate entries.

-- ═══════════════════════════════════════════════════════════════════════════
-- Productivity
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.section("Productivity", "rocket_launch")

-- Focus mode: idle inhibit + silence notifications, one keystroke.
hl.cheat.bind("CTRL + SUPER + F", hl.dsp.exec_cmd(hyprScripts .. "/focus-mode.sh"), "Toggle focus mode")

-- Developer pickers (all use the shared QML picker; fuzzel is the fallback).
hl.cheat.bind("CTRL + SUPER + T", hl.dsp.exec_cmd(hyprScripts .. "/tmux-picker.sh"), "Tmux session/window picker")
hl.cheat.bind("CTRL + SUPER + S", hl.dsp.exec_cmd(hyprScripts .. "/ssh-picker.sh"), "SSH host picker")
hl.cheat.bind(
	"CTRL + SUPER + P",
	hl.dsp.exec_cmd(hyprScripts .. "/repo-file-picker.sh"),
	"Fuzzy file picker (git repo, or ~ fallback)"
)
hl.cheat.bind("CTRL + SUPER + D", hl.dsp.global("quickshell:dockerOpen"), "Docker/Podman container picker")
hl.cheat.bind("SUPER + G", hl.dsp.exec_cmd("qs -c archane ipc call notch toggle reviews"), "Toggle GitHub PR reviews")
hl.cheat.bind("SUPER + ALT + N", hl.dsp.exec_cmd("qs -c archane ipc call notch notifications"), "Toggle notification list")
hl.cheat.bind("CTRL + SUPER + Semicolon", hl.dsp.exec_cmd(hyprScripts .. "/snippet-expander.sh"), "Snippet expander")

-- Quake-style dropdown kitty. First press launches it; subsequent presses toggle visibility.
hl.cheat.bind("SUPER + SHIFT +  RETURN", hl.dsp.exec_cmd(hyprScripts .. "/dropdown-terminal.sh"), "Dropdown terminal")

-- Switch the whole Hyprland config between archane (this) and end-4's.
hl.cheat.bind("CTRL + SUPER + ALT + F12", hl.dsp.exec_cmd("$HOME/.local/bin/archane hypr toggle"), "Switch to end-4 Hyprland config")

-- Flush the cheat manifest after custom sections are added.
hl.cheat.flush()
