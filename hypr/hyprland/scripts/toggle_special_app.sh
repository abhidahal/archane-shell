#!/usr/bin/env bash
# Toggle an app inside a named special workspace.
# Usage: toggle_special_app.sh <special_name> <class_regex> <launch_cmd> [fallback_cmd...]
#
#   press 1 -> the app is launched (or summoned) into special:<name> and shown
#   press 2 -> the special workspace is hidden; the app keeps running
#   press 3 -> shown again, and so on. The app is launched at most once.
#
# <class_regex> is matched case-insensitively as a substring of the Hyprland
# `class` field, so "obsidian" matches "md.obsidian.Obsidian" and "beeper"
# matches "BeeperTexts". Getting that match right is the whole ballgame: when
# it fails the script falls through to the launch branch on *every* press, and
# single-instance Electron apps answer a second launch by re-activating their
# window - which is exactly what made the toggle look like it closed the app
# and immediately reopened it.
#
# Note: `hyprctl dispatch <verb> <args>` was deprecated when Hyprland moved to
# Lua config - the arg is now parsed as Lua code, so classic-form dispatchers
# error. Use their `hl.dsp.*` Lua equivalents instead.

set -uo pipefail

special="$1"; class="$2"; shift 2
ws="special:${special}"

# A slow cold start (Obsidian takes ~12s here) leaves a long window in which a
# second keypress would see "no client yet" and launch again. Serialize on a
# per-special lock so extra presses during startup are dropped instead.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/toggle_special_${special}.lock"
flock -n 9 || exit 0

# address + workspace of the first matching window ("" when none exists).
find_client() {
    hyprctl clients -j | jq -r --arg c "$class" \
        'first(.[] | select(.class | test($c; "i")) | "\(.address) \(.workspace.name)") // ""'
}

is_shown() {
    hyprctl monitors -j | jq -e --arg w "$ws" 'any(.[]; .specialWorkspace.name == $w)' >/dev/null
}

show() { is_shown || hyprctl dispatch "hl.dsp.workspace.toggle_special('${special}')"; }

read -r addr where <<<"$(find_client)"

# ── Already running ────────────────────────────────────────────────────────
if [[ -n "$addr" ]]; then
    if [[ "$where" != "$ws" ]]; then
        # Window escaped the scratchpad (launched from a menu, moved by hand).
        # Address selector avoids re-escaping the class as a regex.
        hyprctl dispatch \
            "hl.dsp.window.move({ workspace = '${ws}', window = 'address:${addr}', follow = false })"
        show
    else
        hyprctl dispatch "hl.dsp.workspace.toggle_special('${special}')"
    fi
    exit
fi

# ── Not running: launch the first candidate that exists ────────────────────
for cmd in "$@"; do
    [[ -z "$cmd" ]] && continue
    eval "command -v ${cmd%% *}" >/dev/null 2>&1 || continue

    hyprctl dispatch "hl.dsp.exec_cmd([[[workspace ${ws} silent] ${cmd}]])"

    # Toggling immediately races window creation: the special workspace is
    # still empty, so it never stays open. Wait for the window to map first.
    for _ in $(seq 60); do
        read -r addr where <<<"$(find_client)"
        [[ -n "$addr" ]] && break
        sleep 0.5
    done

    [[ -n "$addr" ]] && show
    exit
done

exit 1
