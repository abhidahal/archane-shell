#!/usr/bin/env bash
# Summon a window to the current workspace and focus it.
# If no window of <class> exists, launch <cmd> instead.
# Usage: summon_to_current.sh <class> <launch_cmd...>
#
# Note: `hyprctl dispatch <verb> <args>` was deprecated when Hyprland moved to
# Lua config - the arg is now parsed as Lua code, so `hyprctl dispatch exec X`
# errors with "')' expected near X". Dispatchers must be invoked as their
# `hl.dsp.*` Lua form instead.

class="$1"; shift
launch="$*"

if hyprctl clients -j | grep -q "\"class\": \"${class}\""; then
    ws=$(hyprctl activeworkspace -j | grep -oP '"id":\s*\K-?\d+' | head -1)
    hyprctl dispatch "hl.dsp.window.move({ workspace = ${ws}, window = 'class:^${class}\$', follow = false })"
    hyprctl dispatch "hl.dsp.focus({ window = 'class:^${class}\$' })"
else
    hyprctl dispatch "hl.dsp.exec_cmd([[${launch}]])"
fi
