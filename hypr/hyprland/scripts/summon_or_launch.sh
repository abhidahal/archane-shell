#!/usr/bin/env bash
# Summon an existing window (by class regex) to the current workspace and
# focus it. If none exists, fall through to a launch_first_available.sh-style
# chain, running the first candidate whose binary is on PATH.
#
# Usage: summon_or_launch.sh <class_regex> <primary_cmd> [fallback_cmd ...]
#
# Example: summon_or_launch.sh kitty "kitty -1" foot alacritty konsole
#
# Design notes:
#  - `class_regex` is compared with the Hyprland `class` field via `grep` on the
#    JSON output. The regex isn't anchored - for exact match, pass `^cls$` or
#    similar. This mirrors summon_to_current.sh's behavior.
#  - `movetoworkspacesilent + focuswindow` is racy on very fast hardware but
#    matches what other fork scripts do.
#  - The launch loop uses `command -v` on the first word of each candidate so
#    entries can carry args ("kitty -1", "flatpak run ..."). `eval` is used
#    because the first arg is user-facing config and expected to be trusted.
set -eu

class="$1"
shift

# 1. Focus an existing instance if we can find one.
#
# Note: `hyprctl dispatch <verb> <args>` was deprecated when Hyprland moved to
# Lua config - the arg is now parsed as Lua code, so classic-form dispatchers
# error. Use their `hl.dsp.*` Lua equivalents instead.
if hyprctl clients -j 2>/dev/null | grep -q "\"class\": \"${class}\""; then
    ws=$(hyprctl activeworkspace -j | grep -oP '"id":\s*\K-?\d+' | head -1)
    hyprctl dispatch "hl.dsp.window.move({ workspace = ${ws}, window = 'class:^${class}\$', follow = false })"
    hyprctl dispatch "hl.dsp.focus({ window = 'class:^${class}\$' })"
    exit 0
fi

# 2. Otherwise fall through the candidate list.
for cmd in "$@"; do
    [[ -z "$cmd" ]] && continue
    if eval "command -v ${cmd%% *}" >/dev/null 2>&1; then
        eval "$cmd" &
        exit 0
    fi
done

exit 1
