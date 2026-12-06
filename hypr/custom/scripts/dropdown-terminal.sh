#!/usr/bin/env bash
# Quake-style dropdown kitty using Hyprland's built-in special workspace.
#
# The rules.conf entry
#   windowrule = match:class ^(dropdown-term)$, workspace special:dropdown silent
# assigns the window to `special:dropdown` at spawn. `togglespecialworkspace`
# then shows/hides the entire workspace, so the same key opens on first press
# and toggles visibility on every subsequent press.

set -eu

CLASS="dropdown-term"
WS_NAME="dropdown"

exists="$(hyprctl clients -j 2>/dev/null | python3 -c '
import sys, json
want = sys.argv[1]
print("yes" if any(c.get("class") == want for c in json.load(sys.stdin)) else "no")
' "$CLASS")"

if [[ "$exists" != "yes" ]]; then
    if command -v tmux >/dev/null; then
        setsid -f kitty --class "$CLASS" --title "Dropdown" \
            tmux new-session -A -s Dropdown >/dev/null 2>&1
    else
        setsid -f kitty --class "$CLASS" --title "Dropdown" >/dev/null 2>&1
    fi
fi

# `hyprctl dispatch <verb>` was deprecated when Hyprland moved to Lua config -
# the arg is now parsed as Lua code, so classic-form dispatchers error. Use the
# `hl.dsp.*` Lua form instead.
hyprctl dispatch "hl.dsp.workspace.toggle_special('$WS_NAME')" >/dev/null
