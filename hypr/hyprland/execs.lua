-- put former exec-once commands inside the func and former exec commands outside
hl.on("hyprland.start", function()
	-- Bar, wallpaper
	hl.exec_cmd("$HOME/.config/hypr/hyprland/scripts/start_geoclue_agent.sh")
	hl.exec_cmd("qs -c $qsConfig")
	hl.exec_cmd("$HOME/.config/hypr/custom/scripts/__restore_video_wallpaper.sh")

	-- Core components (authentication, lock screen, notification daemon)
	hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
	hl.exec_cmd("hypridle")
	hl.exec_cmd("dbus-update-activation-environment --all")
	-- Second call is a workaround for a race between systemd activation and
	-- Hyprland's initial exec chain. Backgrounded via `bash -c '(...) &'` so
	-- it doesn't block the rest of this startup batch for a full second.
	hl.exec_cmd(
		"bash -c '(sleep 1 && dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP) &'"
	)

	-- Audio
	hl.exec_cmd("easyeffects --hide-window --service-mode")

	-- Clipboard: history
	-- hl.exec_cmd("wl-paste --watch cliphist store")
	hl.exec_cmd(
		"wl-paste --type text --watch bash -c 'cliphist store && qs -c $qsConfig ipc call cliphistService update'"
	)
	hl.exec_cmd(
		"wl-paste --type image --watch bash -c 'cliphist store && qs -c $qsConfig ipc call cliphistService update'"
	)

	-- Cursor
	hl.exec_cmd("hyprctl setcursor Bibata-Modern-Classic 24")

	-- Fork: launch obsidian into its special workspace at startup
	hl.exec_cmd("[workspace special:obsidian silent] obsidian")
	hl.exec_cmd("sleep 1 && hyprpm reload")
end)
