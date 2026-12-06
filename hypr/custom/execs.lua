-- archane autostart additions (end-4's hyprland/execs.lua still runs first).
hl.on("hyprland.start", function()
	hl.exec_cmd("[workspace special:obsidian silent] obsidian")
	hl.exec_cmd("sleep 1 && hyprpm reload")
end)
