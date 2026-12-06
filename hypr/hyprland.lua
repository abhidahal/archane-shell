-- This file sources other files in `hyprland` and `custom` folders.
-- Add your stuff in files in `custom/`.

-- Internal stuff --
require("hyprland.lib")
require("hyprland.services")

-- Environment variables --
require("hyprland.env")
if is_file_exists(HOME .. "/.config/hypr/custom/env.lua") then
	require("custom.env")
end

-- Global shell submap bootstrap (fork keeps this: without a `global` submap
-- registered, keybinds under `submap = global` in the .conf world wouldn't
-- fire. In Lua the equivalent is to reset submap after each start.)
hl.on("hyprland.start", function()
	hl.dispatch(hl.dsp.submap("reset"))
end)

-- Default configurations --
require("hyprland.execs")
require("hyprland.general")
require("hyprland.rules")
require("hyprland.colors")
require("hyprland.keybinds")
require("hyprland.plugins")

-- Custom configurations --
if is_file_exists(HOME .. "/.config/hypr/custom/execs.lua") then
	require("custom.execs")
end
if is_file_exists(HOME .. "/.config/hypr/custom/general.lua") then
	require("custom.general")
end
if is_file_exists(HOME .. "/.config/hypr/custom/rules.lua") then
	require("custom.rules")
end
if is_file_exists(HOME .. "/.config/hypr/custom/keybinds.lua") then
	require("custom.keybinds")
end

-- nwg-displays support --
-- Prefers a hand-written .lua; falls back to loading the .conf via
-- `hyprctl keyword source` at runtime (dispatched during hyprland.start).
if is_file_exists(HOME .. "/.config/hypr/workspaces.lua") then
	require("workspaces")
elseif is_file_exists(HOME .. "/.config/hypr/workspaces.conf") then
	hl.on("hyprland.start", function()
		hl.dispatch("keyword source " .. HOME .. "/.config/hypr/workspaces.conf")
	end)
end
if is_file_exists(HOME .. "/.config/hypr/monitors.lua") then
	require("monitors")
elseif is_file_exists(HOME .. "/.config/hypr/monitors.conf") then
	hl.on("hyprland.start", function()
		hl.dispatch("keyword source " .. HOME .. "/.config/hypr/monitors.conf")
	end)
end

-- Shell overrides --
-- Runtime overrides written by Quickshell (services/HyprlandConfig.qml): game
-- mode, anti-flashbang shader, layout switcher. Generated, not tracked in the
-- repo - the shell creates it on first toggle. Loaded last so it wins over the
-- defaults above, and re-run on every reload, which is what makes an override
-- survive `hyprctl reload`.
--
-- dofile() rather than require(): no package.path setup, and no module cache to
-- defeat when the shell rewrites the file. The old `main.lua` stub tried to
-- source a `.conf`, which the Lua parser refuses; its `general:layout = dwindle`
-- now lives in hyprland/general.lua.
local shellOverrides = HOME .. "/.config/hypr/hyprland/shellOverrides/main.lua"
if is_file_exists(shellOverrides) then
	dofile(shellOverrides)
end
