-- ######## Window rules ########

-- Cascading blur off for all windows (fork default).
hl.window_rule({ match = { class = "^()$", title = "^()$" }, no_blur = false }) -- xwayland context menus
hl.window_rule({ match = { class = ".*" }, no_blur = false })

-- Floating dialogs and file pickers.
local function float_center(title_regex)
	hl.window_rule({ match = { title = title_regex }, float = true, center = true })
end
float_center("^(Open File)(.*)$")
float_center("^(Select a File)(.*)$")
float_center("^(Open Folder)(.*)$")
float_center("^(Save As)(.*)$")
float_center("^(Library)(.*)$")
float_center("^(File Upload)(.*)$")
float_center("^(.*)(wants to save)$")
float_center("^(.*)(wants to open)$")

hl.window_rule({
	match = { title = "^(Choose wallpaper)(.*)$" },
	float = true,
	center = true,
	size = { "(monitor_w*0.60)", "(monitor_h*0.65)" },
})

hl.window_rule({ match = { class = "^(com.gabm.satty)$" }, float = true })

-- Notes app (obsidian).
hl.window_rule({
	match = { class = "^(obsidian)$" },
	center = true,
	opacity = 0.9999,
	workspace = "special:obsidian silent",
})
hl.window_rule({ match = { class = "^(obsidian)(.*)$" }, center = true })

-- File manager (dolphin).
hl.window_rule({
	match = { class = "^(org.kde.dolphin)$" },
	float = true,
	center = true,
	size = { "(monitor_w*0.6)", "(monitor_h*0.6)" },
})

-- Small utility windows.
hl.window_rule({ match = { class = "^(blueberry\\.py)$" }, float = true })
hl.window_rule({ match = { class = "^(guifetch)$" }, float = true }) -- FlafyDev/guifetch

-- Audio mixers.
hl.window_rule({
	match = { class = "^(pavucontrol)$" },
	float = true,
	center = true,
	size = { "(monitor_w*0.45)", "(monitor_h*0.45)" },
})
hl.window_rule({
	match = { class = "^(org.pulseaudio.pavucontrol)$" },
	float = true,
	center = true,
	size = { "(monitor_w*0.45)", "(monitor_h*0.45)" },
})

-- Network manager.
hl.window_rule({
	match = { class = "^(nm-connection-editor)$" },
	float = true,
	center = true,
	size = { "(monitor_w*0.45)", "(monitor_h*0.45)" },
})

-- Misc.
hl.window_rule({ match = { class = "^(code)$" }, opacity = 0.99 })
hl.window_rule({ match = { class = ".*plasmawindowed.*" }, float = true })
hl.window_rule({ match = { class = "kcm_.*" }, float = true })
hl.window_rule({ match = { class = ".*bluedevilwizard" }, float = true })
hl.window_rule({ match = { title = ".*Welcome" }, float = true })
hl.window_rule({
	match = { title = ".*Errands" },
	float = true,
	size = { "(monitor_w*0.15)", "(monitor_h*0.45)" },
})
hl.window_rule({ match = { title = "^(archane Settings)$" }, float = true })

hl.window_rule({
	match = { title = "^(illogical-impulse Settings)$" },
	float = true,
	size = { "(monitor_w*0.46875)", "(monitor_h*0.4444)" },
	move = { "(monitor_w*0.265625)", "(monitor_h*0.03754)" },
	animation = "slide top",
})
hl.window_rule({ match = { title = ".*Shell conflicts.*" }, float = true })
hl.window_rule({
	match = { class = "org.freedesktop.impl.portal.desktop.kde" },
	float = true,
	size = { "(monitor_w*0.60)", "(monitor_h*0.65)" },
})
hl.window_rule({
	match = { class = "^(Zotero)$" },
	float = true,
	size = { "(monitor_w*0.45)", "(monitor_h*0.45)" },
})

-- kde-material-you-colors spawns a hidden window when changing dark/light theme.
hl.window_rule({
	match = { class = "^(plasma-changeicons)$" },
	float = true,
	no_initial_focus = true,
	move = { 999999, 999999 },
})

-- Dolphin's copy dialog jumps to the corner otherwise.
hl.window_rule({ match = { title = "^(Copying — Dolphin)$" }, move = { 40, 80 } })

-- Warp AI terminal insists on tiling.
hl.window_rule({ match = { class = "^dev\\.warp\\.Warp$" }, tile = true })

-- Picture-in-Picture (all browsers): float + keep aspect + pin to corner.
local pip_match = { title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$" }
hl.window_rule({
	match = pip_match,
	float = true,
	keep_aspect_ratio = true,
	pin = true,
	move = { "(monitor_w*0.73)", "(monitor_h*0.72)" },
	size = { "(monitor_w*0.25)", "(monitor_h*0.25)" },
})

-- Tearing for full-screen games and .exe windows.
hl.window_rule({ match = { title = ".*\\.exe" }, immediate = true })
hl.window_rule({ match = { title = ".*minecraft.*" }, immediate = true })
hl.window_rule({ match = { class = "^(steam_app).*" }, immediate = true })

-- Fix JetBrains IDE focus / rerender glitches on transient dialogs.
hl.window_rule({
	match = { class = "^jetbrains-.*$", ["float"] = 1, title = "^$|^\\s$|^win\\d+$" },
	no_initial_focus = true,
})

-- No shadow for tiled windows.
hl.window_rule({ match = { ["float"] = 0 }, no_shadow = true })

-- ######## Workspace rules ########
hl.workspace_rule({ workspace = "special:special", gaps_out = 30 })

-- ######## Layer rules ########

-- Default: xray for every layer.
hl.layer_rule({ match = { namespace = ".*" }, xray = true })

-- Suppress animations on high-frequency / launcher layers.
for _, ns in ipairs({
	"walker",
	"selection",
	"overview",
	"anyrun",
	"indicator.*",
	"osk",
	"hyprpicker",
	"noanim",
}) do
	hl.layer_rule({ match = { namespace = ns }, no_anim = true })
end

-- Blur + alpha-cutoff for common overlay/menu layers.
local function blur_layer(ns)
	hl.layer_rule({ match = { namespace = ns }, blur = true, ignore_alpha = 0.1 })
end
blur_layer("gtk-layer-shell")
blur_layer("launcher")
blur_layer("notifications")
blur_layer("bar[0-9]*")
blur_layer("barcorner.*")
blur_layer("dock[0-9]*")
blur_layer("indicator.*")
blur_layer("overview[0-9]*")
blur_layer("cheatsheet[0-9]*")
blur_layer("sideright[0-9]*")
blur_layer("sideleft[0-9]*")
blur_layer("osk[0-9]*")

hl.layer_rule({ match = { namespace = "logout_dialog" }, blur = true }) -- wlogout
hl.layer_rule({ match = { namespace = "session[0-9]*" }, blur = true })

-- ags sidebar directional animations.
hl.layer_rule({ match = { namespace = "sideleft.*" }, animation = "slide left" })
hl.layer_rule({ match = { namespace = "sideright.*" }, animation = "slide right" })

-- ######## Quickshell (archane) ########

-- Cascading blur across all quickshell:* layers.
hl.layer_rule({
	match = { namespace = "quickshell:.*" },
	blur = true,
	blur_popups = true,
	ignore_alpha = 0.1,
})

-- Per-panel animations & overrides. `no_anim = true` here beats the cascading
-- blur rule (blur still applies) - Hyprland processes rules by declaration
-- order, most recent wins for conflicting effect keys.
hl.layer_rule({ match = { namespace = "quickshell:bar" }, animation = "slide" })
hl.layer_rule({ match = { namespace = "quickshell:notch" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:actionCenter" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:cheatsheet" }, animation = "slide bottom" })
hl.layer_rule({ match = { namespace = "quickshell:dock" }, animation = "slide bottom" })
hl.layer_rule({ match = { namespace = "quickshell:screenCorners" }, animation = "popin 120%", blur = false })
hl.layer_rule({ match = { namespace = "quickshell:lockWindowPusher" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:notificationPopup" }, animation = "fade" })
hl.layer_rule({ match = { namespace = "quickshell:overlay" }, no_anim = true, ignore_alpha = 0.1 })
hl.layer_rule({ match = { namespace = "quickshell:overview" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:osk" }, animation = "slide bottom", order = -1 })
hl.layer_rule({ match = { namespace = "quickshell:polkit" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:popup" }, xray = false, ignore_alpha = 0.1 })
hl.layer_rule({ match = { namespace = "quickshell:mediaControls" }, ignore_alpha = 0.1 })
hl.layer_rule({ match = { namespace = "quickshell:reloadPopup" }, animation = "slide" })
-- Never blur the screenshot/region tools: with ignore_alpha 0.1 + global xray,
-- their translucent dim would be blurred to the wallpaper and hide every window
-- outside the selection. (end-4 avoids this with ignore_alpha 0.79.)
hl.layer_rule({ match = { namespace = "quickshell:regionSelector" }, no_anim = true, blur = false })
hl.layer_rule({ match = { namespace = "quickshell:screenshot" }, no_anim = true, blur = false })
hl.layer_rule({
	match = { namespace = "quickshell:session" },
	blur = true,
	no_anim = true,
	ignore_alpha = 0.1,
})
hl.layer_rule({ match = { namespace = "quickshell:sidebarLeft" }, animation = "slide left" })
hl.layer_rule({ match = { namespace = "quickshell:verticalBar" }, animation = "slide" })

-- ######## Quickshell (waffles) ########
hl.layer_rule({ match = { namespace = "quickshell:wallpaperSelector" }, animation = "slide top" })
hl.layer_rule({ match = { namespace = "quickshell:wNotificationCenter" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:wOnScreenDisplay" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:wStartMenu" }, no_anim = true })
hl.layer_rule({ match = { namespace = "quickshell:wTaskView" }, no_anim = true, ignore_alpha = 0.1 })

-- Launchers need to be FAST.
hl.layer_rule({ match = { namespace = "gtk4-layer-shell" }, no_anim = true })
