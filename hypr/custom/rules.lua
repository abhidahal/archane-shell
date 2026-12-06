-- You can put custom rules here
-- Window/layer rules: https://wiki.hyprland.org/Configuring/Window-Rules/
-- Workspace rules: https://wiki.hyprland.org/Configuring/Workspace-Rules/

-- ######## Window rules ########

-- Uncomment to apply global transparency to all windows:
-- hl.window_rule({match = {class = ".*"}, opacity = {0.89, 0.89}})

-- Disable blur for all xwayland apps
-- hl.window_rule({match = {xwayland = 1}, no_blur = true})

-- Dropdown terminal (spawned by scripts/dropdown-terminal.sh).
-- Window is assigned to `special:dropdown`; the script uses
-- `togglespecialworkspace` so the same key opens on first press and toggles
-- visibility on every subsequent press.
hl.window_rule({ match = { class = "^(dropdown-term)$" }, workspace = "special:dropdown silent" })
hl.window_rule({ match = { class = "^(dropdown-term)$" }, float = true })
hl.window_rule({ match = { class = "^(dropdown-term)$" }, size = { "(monitor_w*0.8)", "(monitor_h*0.45)" } })
hl.window_rule({ match = { class = "^(dropdown-term)$" }, move = { "(monitor_w*0.1)", "(monitor_h*0.25)" } })

-- Zen browser: always fully opaque (ignores global inactive_opacity)
hl.window_rule({ match = { class = "^(zen)$" }, opaque = true })
