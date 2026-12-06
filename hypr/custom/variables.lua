-- archane: required by hyprland/keybinds.lua after hyprland/variables.lua.

-- Run the composed archane shell (~/.config/quickshell/archane) instead of ii.
hl.env("qsConfig", "archane")

local S = "~/.config/hypr/hyprland/scripts/launch_first_available.sh"
browser = S
	.. " 'zen-browser' 'google-chrome-stable' 'firefox' 'brave' 'chromium' 'microsoft-edge-stable' 'opera' 'librewolf'"
officeSoftware = S .. " 'wps' 'onlyoffice-desktopeditors' 'libreoffice' 'org.libreoffice.LibreOffice'"
taskManager = S
	.. " 'flatpak run io.missioncenter.MissionCenter' 'gnome-system-monitor' 'plasma-systemmonitor --page-name Processes' 'command -v btop && kitty -1 fish -c btop'"
