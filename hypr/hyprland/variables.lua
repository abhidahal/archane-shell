-- Default variables.
-- Copy any of these to ~/.config/hypr/custom/variables.lua to override
-- without touching this file (survives dotfiles updates).
--
-- These are intentionally GLOBAL assignments (no `local`) so custom/variables.lua
-- can rebind them. Referenced from hyprland/keybinds.lua.

-- The folder within ~/.config/quickshell containing the config
hl.env("qsConfig", "archane")

-- Application launch chains. Each is a shell command (invoked through hl.dsp.exec_cmd
-- inside a bind) that resolves to the first available candidate. Terminal/Browser
-- also have summon-existing-window behavior wired in keybinds.lua via
-- scripts/summon_or_launch.sh + $TERMINAL / $BROWSER env vars from env.lua.
--
-- PULL REQUESTS ADDING MORE WILL NOT BE ACCEPTED, CONFIG FOR YOURSELF.
local S = "~/.config/hypr/hyprland/scripts/launch_first_available.sh"
terminal = S .. " 'foot' 'kitty -1' 'alacritty' 'wezterm' 'konsole' 'kgx' 'uxterm' 'xterm'"
fileManager = S .. " 'dolphin' 'nautilus' 'nemo' 'thunar' 'kitty -1 fish -c yazi'"
browser = S
	.. " 'zen-browser' 'google-chrome-stable' 'firefox' 'brave' 'chromium' 'microsoft-edge-stable' 'opera' 'librewolf'"
codeEditor = S
	.. " 'windsurf' 'antigravity' 'code' 'codium' 'cursor' 'zed' 'zedit' 'zeditor' 'kate' 'gnome-text-editor' 'emacs' 'command -v nvim && kitty -1 nvim' 'command -v micro && kitty -1 micro'"
officeSoftware = S .. " 'wps' 'onlyoffice-desktopeditors' 'libreoffice' 'org.libreoffice.LibreOffice'"
textEditor = S .. " 'kate' 'gnome-text-editor' 'emacs'"
volumeMixer = S .. " 'pavucontrol-qt' 'pavucontrol'"
-- end4-pC's settings is a panel inside the shell (no standalone settings.qml),
-- so toggle it over IPC; fall back to a system settings app if the shell is down.
settingsApp = "qs -c $qsConfig ipc call TEST_ALIVE ping >/dev/null 2>&1"
	.. " && qs -c $qsConfig ipc call settings toggle"
	.. " || XDG_CURRENT_DESKTOP=gnome "
	.. S
	.. " 'systemsettings' 'gnome-control-center' 'better-control'"
taskManager = S
	.. " 'missioncenter' 'flatpak run io.missioncenter.MissionCenter' 'gnome-system-monitor' 'plasma-systemmonitor --page-name Processes' 'command -v btop && kitty -1 fish -c btop'"

workspaceGroupSize = 10
