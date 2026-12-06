-- Ported from keybinds.conf on 2026-08-02.
--
-- Bind-flag mapping (hl.bind metadata table):
--   bind         → hl.bind(k, disp)
--   bindd        → hl.bind(k, disp, { description = "..." })
--   bindt        → { transparent = true }
--   bindl        → { locked = true }
--   binde        → { repeating = true }
--   bindm        → { mouse = true }
--   bindn        → { non_consuming = true }
--   bindr        → { release = true }
--   bindi        → { ignore_mods = true }
--   bindp        → { non_consuming = true } (best-effort mapping)
--   combined flags stack, e.g. { locked = true, repeating = true }.
--
-- Cheatsheet DSL (see hyprland/lib/init.lua for full docs):
--   hl.cheat.section(name, icon)                     -- open a category
--   hl.cheat.column_break()                          -- next section → new column
--   hl.cheat.bind(keychord, action, name [, opts])   -- visible row + real bind
--   hl.cheat.hide(keychord, action [, opts])         -- real bind, hidden from cheatsheet
--   hl.cheat.show(mods, key, name)                   -- display-only pseudo row
--
-- Read the file top-to-bottom: three-column shape (keychord → action → name)
-- keeps every visible bind aligned. Section metadata is flushed to
-- ~/.config/hypr/cheat_categories.json for the QML shell to read live.
--
-- Number / direction ranges: a hl.cheat.show(...) pseudo row summarizes the
-- whole group ("Focus workspace ALT + Hash", "Focus in direction ALT + H/J/K/L");
-- the individual keys are all hl.cheat.hide so they don't clutter the display.

require("hyprland.lib")
require("hyprland.variables")
if is_file_exists(HOME .. "/.config/hypr/custom/variables.lua") then
	require("custom.variables")
end

local qsIpcCall = "qs -c $qsConfig ipc call"
-- Probes whether QuickShell is running. Exit code is what matters (255 when
-- the instance is unreachable, 0 when it's alive) - the real IpcHandler in
-- shell.qml exists purely so this call returns cleanly instead of printing
-- "Target not found." to stderr on every keybind.
local qsIsAlive = qsIpcCall .. " TEST_ALIVE ping"
local hyprScripts = "$HOME/.config/hypr/custom/scripts" -- archane scripts
local upstreamScripts = "$HOME/.config/hypr/hyprland/scripts" -- end-4 scripts
local qsScripts = "$HOME/.config/quickshell/$qsConfig/scripts"

-- ═══════════════════════════════════════════════════════════════════════════
-- Shell
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.section("Shell", "terminal")

hl.cheat.bind("ALT + Space", hl.dsp.global("quickshell:searchToggle"), "Toggle search")
hl.cheat.bind("SUPER + TAB", hl.dsp.global("quickshell:overviewWorkspacesToggle"), "Toggle workspace overview")
hl.cheat.hide("ALT + Space", hl.dsp.exec_cmd(qsIsAlive .. " || pkill fuzzel || fuzzel"))
hl.cheat.bind(
	"ALT + Semicolon",
	hl.dsp.global("quickshell:overviewShellCommand"),
	"Toggle shell command",
	{ transparent = true }
)
hl.cheat.hide(
	"ALT + Space",
	hl.dsp.global("quickshell:searchToggleReleaseInterrupt"),
	{ transparent = true, non_consuming = true, ignore_mods = true }
)
hl.cheat.hide("SUPER + mouse:272", hl.dsp.global("quickshell:searchToggleReleaseInterrupt"))
hl.cheat.hide("SUPER + mouse:273", hl.dsp.global("quickshell:searchToggleReleaseInterrupt"))
hl.cheat.hide("SUPER + mouse:274", hl.dsp.global("quickshell:searchToggleReleaseInterrupt"))
hl.cheat.hide("ALT + mouse:275", hl.dsp.global("quickshell:searchToggleReleaseInterrupt"))
hl.cheat.hide("SUPER + mouse:276", hl.dsp.global("quickshell:searchToggleReleaseInterrupt"))
hl.cheat.hide("SUPER + mouse:277", hl.dsp.global("quickshell:searchToggleReleaseInterrupt"))
hl.cheat.hide("SUPER + mouse_up", hl.dsp.global("quickshell:searchToggleReleaseInterrupt"))
hl.cheat.hide("SUPER + mouse_down", hl.dsp.global("quickshell:searchToggleReleaseInterrupt"))
-- Hold-to-show workspace numbers. `ignore_mods = true` is what actually enables
-- press+release firing on the `__lua` dispatcher - without it the bind latches
-- (numbers stay on after release). Same combination end4 uses upstream for
-- SUPER_L / SUPER_R; this fork wires it to ALT_L.
hl.bind("ALT_L", hl.dsp.global("quickshell:workspaceNumber"), { ignore_mods = true, transparent = true })
hl.bind("ALT_R", hl.dsp.global("quickshell:workspaceNumber"), { ignore_mods = true, transparent = true })

hl.cheat.bind("SUPER + V", hl.dsp.global("quickshell:overviewClipboardToggle"), "Clipboard history >> clipboard")
hl.cheat.hide(
	"SUPER + V",
	hl.dsp.exec_cmd(
		qsIsAlive .. " || pkill fuzzel || cliphist list | fuzzel --match-mode fzf --dmenu | cliphist decode | wl-copy"
	)
)
hl.cheat.bind("SUPER + Period", hl.dsp.global("quickshell:overviewEmojiToggle"), "Copy an emoji")
hl.cheat.hide(
	"SUPER + Period",
	hl.dsp.exec_cmd(qsIsAlive .. " || pkill fuzzel || " .. hyprScripts .. "/fuzzel-emoji.sh copy")
)

-- ═══════════════════════════════════════════════════════════════════════════
-- Panels
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.section("Panels", "dashboard")

hl.cheat.bind("SUPER + Slash", hl.dsp.global("quickshell:cheatsheetToggle"), "Toggle cheatsheet")
hl.cheat.bind("SUPER + A", hl.dsp.global("quickshell:notchAiToggle"), "Toggle AI chat")
hl.cheat.bind("SUPER + Q", hl.dsp.global("quickshell:pinBoardToggle"), "Toggle Pin Board")
hl.cheat.hide("SUPER + ALT + A", hl.dsp.global("quickshell:sidebarLeftToggleDetach"))
hl.cheat.bind("SUPER + M", hl.dsp.global("quickshell:notchMediaTab"), "Toggle media tab")
hl.cheat.bind("SUPER + S", hl.dsp.global("quickshell:notchQuickSettingsTab"), "Toggle quick settings")
hl.cheat.bind("SUPER + D", hl.dsp.global("quickshell:notchToolsTab"), "Toggle tools")
hl.cheat.bind("SUPER + N", hl.dsp.global("quickshell:notchNotesTab"), "Toggle notes")
hl.cheat.bind("SUPER + B", hl.dsp.global("quickshell:barToggle"), "Toggle notch visibility")
hl.cheat.bind(
	"ALT + SUPER + B",
	hl.dsp.exec_cmd("killall ags agsv1 gjs ydotool qs quickshell; qs -c $qsConfig &"),
	"Restart widgets"
)
hl.cheat.bind("SUPER + Escape", hl.dsp.global("quickshell:notchDashboard"), "Toggle notch dashboard")
hl.cheat.bind("SUPER + Backspace", hl.dsp.global("quickshell:sessionToggle"), "Toggle session menu")
hl.cheat.hide("CTRL + ALT + Delete", hl.dsp.exec_cmd(qsIsAlive .. " || pkill wlogout || wlogout -p layer-shell"))
hl.cheat.bind(
	"SHIFT + SUPER + ALT + Slash",
	hl.dsp.exec_cmd("qs -p $HOME/.config/quickshell/$qsConfig/welcome.qml"),
	"Launch welcome app"
)
hl.cheat.bind("XF86Presentation", hl.dsp.global("quickshell:panelFamilyCycle"), "Cycle panel family")

-- ═══════════════════════════════════════════════════════════════════════════
-- Utilities
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.section("Utilities", "build")

hl.cheat.bind("Print", hl.dsp.global("quickshell:regionScreenshot"), "Screenshot region")
hl.cheat.hide(
	"Print",
	hl.dsp.exec_cmd(qsIsAlive .. " || pidof slurp || hyprshot --freeze --clipboard-only --mode region --silent")
)
hl.cheat.show("SUPER", "Print", "Screenshot Screen and Save File")
hl.cheat.hide("SUPER + Print", hl.dsp.exec_cmd("grim - | wl-copy"), { locked = true, non_consuming = true })
hl.cheat.hide(
	"SUPER + Print",
	hl.dsp.exec_cmd(
		'bash -c \'SCREENSHOT_DIR="$(xdg-user-dir PICTURES)/Screenshots"; mkdir -p "$SCREENSHOT_DIR"; SCREENSHOT_FILE="$SCREENSHOT_DIR/Screenshot_$(date +%Y-%m-%d_%H.%M.%S).png"; grim "$SCREENSHOT_FILE"; ACTION=$(notify-send "Screenshot Saved" "Saved to <b>$SCREENSHOT_FILE</b>\\n<i>Flick right to dismiss!</i>" -a "Screenshot" -p -h "string:image-path:$SCREENSHOT_FILE" -t 6000 -i "image-x-generic" -A "openFolder=Open Folder"); [[ "$ACTION" == *openFolder ]] && xdg-open "$SCREENSHOT_DIR"\''
	),
	{ locked = true, non_consuming = true }
)

hl.cheat.bind("ALT + Print", hl.dsp.global("quickshell:regionOcr"), "OCR Character recognition")
hl.cheat.hide(
	"ALT + Print",
	hl.dsp.exec_cmd(
		qsIsAlive
			.. " || pidof slurp || grim -g \"$(slurp $SLURP_ARGS)\" \"/tmp/ocr_image.png\" && tesseract \"/tmp/ocr_image.png\" stdout -l $(tesseract --list-langs | awk 'NR>1{print $1}' | tr '\\\\n' '+' | sed 's/\\\\+$/\\\\n/') | wl-copy && rm \"/tmp/ocr_image.png\""
	)
)

hl.cheat.bind("ALT + SHIFT + Print", hl.dsp.global("quickshell:regionSearch"), "Google Lens")
hl.cheat.hide(
	"ALT + SHIFT + Print",
	hl.dsp.exec_cmd(qsIsAlive .. " || pidof slurp || " .. hyprScripts .. "/snip_to_search.sh")
)

hl.cheat.bind("SUPER + R", hl.dsp.global("quickshell:regionRecord"), "Record region (no sound)", { locked = true })
hl.cheat.hide("SUPER + R", hl.dsp.exec_cmd(qsIsAlive .. " || " .. qsScripts .. "/videos/record.sh"), { locked = true })
hl.cheat.bind(
	"SUPER + SHIFT + R",
	hl.dsp.exec_cmd(qsScripts .. "/videos/record.sh --fullscreen"),
	"Record screen (no sound)",
	{ locked = true }
)
hl.cheat.bind(
	"SUPER + SHIFT + ALT + R",
	hl.dsp.exec_cmd(qsScripts .. "/videos/record.sh --fullscreen --sound"),
	"Record screen (with sound)",
	{ locked = true }
)

hl.cheat.bind("SUPER + K", hl.dsp.global("quickshell:keyboardClickToggle"), "Toggle keyboard sound")
hl.cheat.bind("SUPER + SHIFT + K", hl.dsp.global("quickshell:oskToggle"), "Toggle on-screen keyboard")
hl.cheat.bind("SUPER + C", hl.dsp.exec_cmd("hyprpicker -a"), "Color picker")
hl.cheat.bind("SUPER + SHIFT + I", hl.dsp.global("quickshell:idleInhibitorToggle"), "Toggle Idle Inhibitor")
hl.cheat.bind("SUPER + SHIFT + T", hl.dsp.global("quickshell:screenTranslate"), "Translate screen content")
hl.cheat.bind(
	"SUPER + SHIFT + ALT + mouse:273",
	hl.dsp.exec_cmd(upstreamScripts .. "/ai/primary-buffer-query.sh"),
	"Generate AI summary for selected text"
)

-- ═══════════════════════════════════════════════════════════════════════════
-- Workspace
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.column_break()
hl.cheat.section("Workspace", "grid_view")

-- Pseudo bind: summarizes the 20 silent workspace-focus binds below
-- (Alt+1..10 top-row + Alt+KP1..KP0 numpad) as one cheatsheet row.
hl.cheat.show("ALT", "Hash", "Focus workspace")

for i = 1, 10 do
	hl.cheat.hide("ALT + " .. (i % 10), function()
		hl.dispatch(hl.dsp.focus({ workspace = workspace_in_group(i) }))
	end)
end
local kpnames = { "KP_1", "KP_2", "KP_3", "KP_4", "KP_5", "KP_6", "KP_7", "KP_8", "KP_9", "KP_0" }
for i = 1, 10 do
	hl.cheat.hide("ALT + " .. kpnames[i], function()
		hl.dispatch(hl.dsp.focus({ workspace = workspace_in_group(i) }))
	end)
end

hl.cheat.show("SUPER", "←/→", "Focus available monitor left/right")
hl.cheat.hide("SUPER + Right", hl.dsp.focus({ workspace = "m+1" }))
hl.cheat.hide("SUPER + Left", hl.dsp.focus({ workspace = "m-1" }))

hl.cheat.show("SUPER", "`", "Last workspace")
hl.cheat.hide("SUPER + Grave", hl.dsp.focus({ workspace = "previous" }))

hl.cheat.show("SUPER", "Scroll ↑/↓", "Focus workspace left/right")
hl.cheat.hide("SUPER + mouse_up", hl.dsp.focus({ workspace = "+1" }))
hl.cheat.hide("SUPER + mouse_down", hl.dsp.focus({ workspace = "-1" }))

hl.cheat.bind("ALT + O", hl.dsp.workspace.toggle_special("special"), "Toggle scratchpad")
hl.cheat.hide("ALT + mouse:275", hl.dsp.workspace.toggle_special("special"))
hl.cheat.bind(
	"ALT + SHIFT + O",
	hl.dsp.window.move({ workspace = "special:special", follow = false }),
	"Send to scratchpad"
)

-- ═══════════════════════════════════════════════════════════════════════════
-- Window
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.section("Window", "select_window")

hl.cheat.bind("SUPER + mouse:272", hl.dsp.window.drag(), "Move", { mouse = true })
hl.cheat.hide("SUPER + mouse:274", hl.dsp.window.drag(), { mouse = true })
hl.cheat.bind("SUPER + mouse:273", hl.dsp.window.resize(), "Resize", { mouse = true })

hl.cheat.show("ALT", "←/↑/→/↓", "Resize active window")
hl.cheat.hide("ALT + Left", hl.dsp.window.resize({ x = -20, y = 0, relative = true }), { repeating = true })
hl.cheat.hide("ALT + Right", hl.dsp.window.resize({ x = 20, y = 0, relative = true }), { repeating = true })
hl.cheat.hide("ALT + Up", hl.dsp.window.resize({ x = 0, y = -20, relative = true }), { repeating = true })
hl.cheat.hide("ALT + Down", hl.dsp.window.resize({ x = 0, y = 20, relative = true }), { repeating = true })
hl.cheat.bind("ALT + Tab", hl.dsp.focus({ last = true }), "Last Active Window")

hl.cheat.show("ALT", "H/J/K/L", "Focus in direction")
hl.cheat.hide("ALT + H", hl.dsp.focus({ direction = "l" }))
hl.cheat.hide("ALT + L", hl.dsp.focus({ direction = "r" }))
hl.cheat.hide("ALT + K", hl.dsp.focus({ direction = "u" }))
hl.cheat.hide("ALT + J", hl.dsp.focus({ direction = "d" }))

hl.cheat.show("ALT + SHIFT", "H/J/K/L", "Move active window")
hl.cheat.hide("ALT + SHIFT + H", hl.dsp.window.move({ direction = "l" }))
hl.cheat.hide("ALT + SHIFT + L", hl.dsp.window.move({ direction = "r" }))
hl.cheat.hide("ALT + SHIFT + K", hl.dsp.window.move({ direction = "u" }))
hl.cheat.hide("ALT + SHIFT + J", hl.dsp.window.move({ direction = "d" }))

hl.cheat.show("ALT", "H/J/K/L", "Focus in direction")
hl.cheat.hide("ALT + H", hl.dsp.focus({ direction = "l" }))
hl.cheat.hide("ALT + L", hl.dsp.focus({ direction = "r" }))
hl.cheat.hide("ALT + K", hl.dsp.focus({ direction = "u" }))
hl.cheat.hide("ALT + J", hl.dsp.focus({ direction = "d" }))

hl.cheat.show("ALT", "F4/Backspace", "Close window")
hl.cheat.hide("ALT + F4", hl.dsp.window.close())
hl.cheat.hide("ALT + Backspace", hl.dsp.window.close())

hl.cheat.bind("SUPER + SHIFT + ALT + Q", hl.dsp.exec_cmd("hyprctl kill"), "Forcefully zap a window")

-- ═══════════════════════════════════════════════════════════════════════════
-- Window Movement
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.section("Window Movement", "open_with")

-- Silent send (window moves, focus stays here). Numbered range (1..10 + numpad)
-- is summarized by the pseudo bind below.
hl.cheat.show("ALT + CTRL", "Hash", "Send to workspace silent")
for i = 1, 10 do
	hl.cheat.hide("ALT + CTRL + " .. (i % 10), function()
		hl.dispatch(hl.dsp.window.move({ workspace = workspace_in_group(i), follow = false }))
	end)
end
for i = 1, 10 do
	hl.cheat.hide("ALT + CTRL + " .. kpnames[i], function()
		hl.dispatch(hl.dsp.window.move({ workspace = workspace_in_group(i), follow = false }))
	end)
end

-- Follow send (window moves and focus follows).
hl.cheat.show("ALT + SHIFT", "Hash", "Send to workspace")
for i = 1, 10 do
	hl.cheat.hide("ALT + SHIFT + " .. (i % 10), function()
		hl.dispatch(hl.dsp.window.move({ workspace = workspace_in_group(i), follow = true }))
	end)
end
for i = 1, 10 do
	hl.cheat.hide("ALT + SHIFT + " .. kpnames[i], function()
		hl.dispatch(hl.dsp.window.move({ workspace = workspace_in_group(i), follow = true }))
	end)
end

hl.cheat.show("ALT + CTRL", "Scroll ↑/↓", "Send to workspace silent left/right")
hl.cheat.hide("ALT + CTRL + mouse_down", hl.dsp.window.move({ workspace = "r-1", follow = false }))
hl.cheat.hide("ALT + CTRL + mouse_up", hl.dsp.window.move({ workspace = "r+1", follow = false }))
hl.cheat.hide("ALT + CTRL + Right", hl.dsp.window.move({ workspace = "r+1", follow = false }))
hl.cheat.hide("ALT + CTRL + Left", hl.dsp.window.move({ workspace = "r-1", follow = false }))

hl.cheat.show("ALT + SHIFT", "Scroll ↑/↓", "Send to workspace left/right")
hl.cheat.hide("ALT + SHIFT + mouse_down", hl.dsp.window.move({ workspace = "r-1", follow = true }))
hl.cheat.hide("ALT + SHIFT + mouse_up", hl.dsp.window.move({ workspace = "r+1", follow = true }))
hl.cheat.hide("ALT + SHIFT + Right", hl.dsp.window.move({ workspace = "r+1", follow = true }))
hl.cheat.hide("ALT + SHIFT + Left", hl.dsp.window.move({ workspace = "r-1", follow = true }))

hl.cheat.show("ALT", "Page_↑/↓", "Change workspace collection left/right")
hl.cheat.hide("ALT + Page_Down", hl.dsp.focus({ workspace = "r+11" }))
hl.cheat.hide("ALT + Page_Up", hl.dsp.focus({ workspace = "r-11" }))

-- ═══════════════════════════════════════════════════════════════════════════
-- Window Modes
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.section("Window Modes", "aspect_ratio")

hl.cheat.bind("SUPER + W", hl.dsp.window.float({ action = "toggle" }), "Float/Tile")
hl.cheat.bind("SUPER + P", hl.dsp.window.pin(), "Pin")
hl.cheat.bind("SUPER + SHIFT + P", hl.dsp.window.pseudo({ action = "toggle" }), "Toggle Pseudo")
hl.cheat.bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), "Maximize")
hl.cheat.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), "Fullscreen")
-- TODO(no-canonical-hl.dsp-form): fullscreen no-arg - hl.dsp.exec_cmd("hyprctl dispatch X") doesn't fire (aa787f5), and end4 always passes mode+action. Left as-is; may not work.
hl.cheat.hide("F11", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.cheat.bind(
	"SUPER + ALT + F",
	hl.dsp.window.fullscreen_state({ internal = 0, client = 3, action = "toggle" }),
	"Fullscreen spoof"
)
hl.cheat.bind(
	"SUPER + Backslash",
	hl.dsp.window.resize({ x = 1200, y = 640, "exact" }),
	"Resize active window to 1200x640"
)
hl.cheat.bind(
	"SUPER + Semicolon",
	hl.dsp.window.set_prop({ prop = "opaque", value = "toggle" }),
	"Toggle Opacity for active window",
	{ locked = true }
)
hl.cheat.bind(
	"SUPER + Apostrophe",
	hl.dsp.window.set_prop({ prop = "no_blur", value = "toggle" }),
	"Toggle Per-Window Blur for active window",
	{ locked = true }
)

-- ═══════════════════════════════════════════════════════════════════════════
-- (Uncategorized) test / demo notifications - deliberately hidden.
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.hide(
	"SUPER + ALT + F11",
	hl.dsp.exec_cmd(
		'bash -c \'RANDOM_IMAGE=$(find ~/Pictures -type f | grep -v -i "nipple" | grep -v -i "pussy" | shuf -n 1); ACTION=$(notify-send "Test notification with body image" "This notification should contain your user account <b>image</b> and <a href=\\"https://discord.com/app\\">Discord</a> <b>icon</b>. Oh and here is a random image in your Pictures folder: <img src=\\"$RANDOM_IMAGE\\" alt=\\"Testing image\\"/>" -a "Hyprland keybind" -p -h "string:image-path:/var/lib/AccountsService/icons/$USER" -t 6000 -i "discord" -A "openImage=Profile image" -A "action2=Open the random image" -A "action3=Useless button"); [[ $ACTION == *openImage ]] && xdg-open "/var/lib/AccountsService/icons/$USER"; [[ $ACTION == *action2 ]] && xdg-open "$RANDOM_IMAGE"\''
	)
)
hl.cheat.hide(
	"SUPER + ALT + F12",
	hl.dsp.exec_cmd(
		'bash -c \'RANDOM_IMAGE=$(find ~/Pictures -type f | grep -v -i "nipple" | grep -v -i "pussy" | shuf -n 1); ACTION=$(notify-send "Test notification" "This notification should contain a random image in your <b>Pictures</b> folder and <a href=\\"https://discord.com/app\\">Discord</a> <b>icon</b>.\\n<i>Flick right to dismiss!</i>" -a "Discord (fake)" -p -h "string:image-path:$RANDOM_IMAGE" -t 6000 -i "discord" -A "openImage=Profile image" -A "action2=Useless button"); [[ $ACTION == *openImage ]] && xdg-open "/var/lib/AccountsService/icons/$USER"\''
	)
)
hl.cheat.hide(
	"SUPER + ALT + Equal",
	hl.dsp.exec_cmd("notify-send 'Urgent notification' 'Ah hell no' -u critical -a 'Hyprland keybind'")
)

-- ═══════════════════════════════════════════════════════════════════════════
-- Session
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.column_break()
hl.cheat.section("Session", "power_settings_new")

hl.cheat.bind("SUPER + L", hl.dsp.exec_cmd("loginctl lock-session"), "Lock")
hl.cheat.bind(
	"SUPER + SHIFT + L",
	hl.dsp.exec_cmd("systemctl suspend || loginctl suspend"),
	"Suspend system",
	{ locked = true }
)
-- hl.bind("switch:on:Lid Switch", hl.dsp.exec_cmd("systemctl suspend || loginctl suspend"), { locked = true })
hl.cheat.bind("CTRL + SUPER + ALT + Backspace", hl.dsp.exec_cmd("systemctl poweroff || loginctl poweroff"), "Power off")

-- ═══════════════════════════════════════════════════════════════════════════
-- Virtual machines
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.section("Virtual machines", "computer")

hl.define_submap("virtual-machine", function()
	hl.bind("SUPER + ALT + F1", function()
		hl.dispatch(hl.dsp.exec_cmd("notify-send 'Exited Virtual Machine submap' 'Keybinds re-enabled' -a 'Hyprland'"))
		hl.dispatch(hl.dsp.submap("reset"))
	end, { submap_universal = true })
end)
hl.cheat.bind("SUPER + ALT + F1", function()
	hl.dispatch(
		hl.dsp.exec_cmd(
			"notify-send 'Entered Virtual Machine submap' 'Keybinds disabled. Hit Super+Alt+F1 to escape' -a 'Hyprland'"
		)
	)
	hl.dispatch(hl.dsp.submap("virtual-machine"))
end, "Enter virtual machine mode")

-- ═══════════════════════════════════════════════════════════════════════════
-- Screen (zoom, wallpaper, brightness, night light)
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.section("Screen", "monitor")

hl.cheat.show("SUPER", "+/-", "Zoom in/out")
hl.cheat.hide("SUPER + Minus", hl.dsp.exec_cmd(hyprScripts .. "/zoom.sh decrease 0.3"), { repeating = true })
hl.cheat.hide("SUPER + Equal", hl.dsp.exec_cmd(hyprScripts .. "/zoom.sh increase 0.3"), { repeating = true })
hl.cheat.hide("SUPER + KP_Subtract", hl.dsp.exec_cmd(qsIpcCall .. " zoom zoomOut"), { repeating = true })
hl.cheat.hide("SUPER + KP_Add", hl.dsp.exec_cmd(qsIpcCall .. " zoom zoomIn"), { repeating = true })
hl.cheat.hide(
	"SUPER + KP_Subtract",
	hl.dsp.exec_cmd(qsIsAlive .. " || " .. hyprScripts .. "/zoom.sh decrease 0.1"),
	{ repeating = true }
)
hl.cheat.hide(
	"SUPER + KP_Add",
	hl.dsp.exec_cmd(qsIsAlive .. " || " .. hyprScripts .. "/zoom.sh increase 0.1"),
	{ repeating = true }
)

hl.cheat.bind("ALT + SUPER + W", hl.dsp.global("quickshell:wallpaperSelectorToggle"), "Toggle wallpaper selector")
hl.cheat.bind("CTRL + SUPER + ALT + W", hl.dsp.global("quickshell:wallpaperSelectorRandom"), "Select random wallpaper")
-- hl.cheat.bind(
-- 	"CTRL + SUPER + W",
-- 	hl.dsp.exec_cmd(qsIsAlive .. " || " .. qsScripts .. "/colors/switchwall.sh"),
-- 	"Change wallpaper"
-- )

hl.cheat.show("Brightness", "+/-", "Brightness up/down")
hl.cheat.hide(
	"XF86MonBrightnessUp",
	hl.dsp.exec_cmd(qsIpcCall .. " brightness increment || brightnessctl s 5%+"),
	{ locked = true, repeating = true }
)
hl.cheat.hide(
	"XF86MonBrightnessDown",
	hl.dsp.exec_cmd(qsIpcCall .. " brightness decrement || brightnessctl s 5%-"),
	{ locked = true, repeating = true }
)

hl.cheat.bind("SUPER + SHIFT + N", hl.dsp.global("quickshell:nightLightToggle"), "Toggle night light")

-- ═══════════════════════════════════════════════════════════════════════════
-- Media (playback + mic)
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.section("Media", "music_note")

hl.cheat.show("", "⏮/⏭", "Previous/Next track")
local mediaNext =
	'playerctl next || playerctl position `bc <<< "100 * $(playerctl metadata mpris:length) / 1000000 / 100"`'
hl.cheat.hide("XF86AudioNext", hl.dsp.exec_cmd(mediaNext), { locked = true })
hl.cheat.hide("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

hl.cheat.show("", "▶/⏸", "Play/pause")
hl.cheat.hide("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.cheat.hide("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })

hl.cheat.bind(
	"SUPER + ALT + M",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"),
	"Toggle microphone mute",
	{ locked = true }
)

hl.cheat.show("Volume", "+/-", "Increase/Decrease output volume")
hl.cheat.hide(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%+ -l 1.5"),
	{ locked = true, repeating = true }
)
hl.cheat.hide(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-"),
	{ locked = true, repeating = true }
)
hl.cheat.hide(
	"ALT + XF86AudioRaiseVolume",
	hl.dsp.exec_cmd(qsIpcCall .. " brightness increment || brightnessctl s 5%+"),
	{ locked = true, repeating = true }
)
hl.cheat.hide(
	"ALT + XF86AudioLowerVolume",
	hl.dsp.exec_cmd(qsIpcCall .. " brightness decrement || brightnessctl s 5%-"),
	{ locked = true, repeating = true }
)
hl.cheat.hide("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SINK@ toggle"), { locked = true })
hl.cheat.hide("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"), { locked = true })

-- ═══════════════════════════════════════════════════════════════════════════
-- Apps
-- ═══════════════════════════════════════════════════════════════════════════
hl.cheat.section("Apps", "apps")

hl.cheat.bind(
	"ALT + X",
	hl.dsp.exec_cmd(
		hyprScripts
			.. '/toggle_special_app.sh obsidian obsidian "obsidian obsidian://open?vault=Documents" "gedit" "kate" "gnome-text-editor" "emacs"'
	),
	"Note App (special workspace toggle)"
)

hl.cheat.bind(
	"ALT + M",
	hl.dsp.exec_cmd(hyprScripts .. '/toggle_special_app.sh beeper beeper "beeper --no-sandbox"'),
	"Messaging Hub"
)

hl.cheat.bind("SUPER + I", hl.dsp.exec_cmd(settingsApp), "Settings app")
hl.cheat.bind(
	"SUPER + E",
	hl.dsp.exec_cmd(hyprScripts .. '/summon_to_current.sh org.kde.dolphin "dolphin"'),
	"File manager"
)
hl.cheat.bind("SUPER + T", hl.dsp.exec_cmd(hyprScripts .. '/launch_first_available.sh "errands"'), "Todo Manager")
hl.cheat.bind(
	"ALT + B",
	hl.dsp.exec_cmd(
		hyprScripts
			.. '/summon_or_launch.sh "${BROWSER}" "${BROWSER}" "zen-browser" "google-chrome-stable" "firefox" "brave" "chromium" "microsoft-edge-stable" "opera" "librewolf"'
	),
	"Browser"
)
hl.cheat.bind("ALT + C", hl.dsp.exec_cmd(codeEditor), "Code editor")
hl.cheat.bind("ALT + SUPER + V", hl.dsp.exec_cmd(volumeMixer), "Volume mixer")
hl.cheat.bind(
	"ALT + Return",
	hl.dsp.exec_cmd(
		hyprScripts
			.. [[/summon_or_launch.sh "${TERMINAL}" 'kitty -1 sh -c "tmux new-session -A -s Base"' "foot" "alacritty" "wezterm" "konsole" "kgx" "uxterm" "xterm"]]
	),
	"Terminal"
)

hl.cheat.bind(
	"ALT + P",
	hl.dsp.exec_cmd([[
    title=$(hyprctl activewindow -j | jq -r '.title | sub(" — .*"; "")')
    selector_args=$(printf -- '--search=%q' "$title")
    rofi-rbw  --selector-args="$selector_args"
  ]]),
	"password"
)
-- Absolute path on purpose: huly is an AppImage in ~/.local/bin, which is not
-- on the PATH Hyprland hands to exec'd children (see env.lua).
hl.cheat.bind(
	"ALT + N",
	hl.dsp.exec_cmd(hyprScripts .. '/toggle_special_app.sh huly huly "$HOME/.local/bin/huly --no-sandbox"'),
	"Huly"
)
hl.cheat.bind("SUPER + SHIFT + X", hl.dsp.exec_cmd("firefoxpwa site launch ${ICLOUDPWA}"), "Launch iCloud PWA")
hl.cheat.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd(taskManager), "Task manager")
hl.cheat.bind("CTRL + SUPER + SHIFT + ALT + W", hl.dsp.exec_cmd(officeSoftware), "Office software")

-- Flush the cheat manifest (icons + column-break markers) once, after all
-- sections have been declared. Section() calls only mark it dirty; without
-- this call the manifest never gets written except via the config.reloaded /
-- hyprland.start safety nets in hyprland/lib/init.lua.
hl.cheat.flush()

-- ═══════════════════════════════════════════════════════════════════════════
-- Keybind capture (cheatsheet editor)
-- ═══════════════════════════════════════════════════════════════════════════
-- Entered by the shell while the cheatsheet is capturing a new chord. The
-- catchall swallows every bind so that pressing e.g. SUPER + L records the
-- chord instead of locking the screen; non_consuming still forwards the key to
-- the focused surface, so QML sees it and decodes it.
--
-- Cancel/Escape is handled in QML, not with a second bind here, so there is no
-- question of which bind matches first inside the submap.
hl.define_submap("keybind-capture", function()
	hl.bind("catchall", hl.dsp.no_op(), { non_consuming = true })
end)
hl.bind("SUPER + SHIFT + I", hl.dsp.global("quickshell:settingsToggle"), { description = "Toggle settings" })
