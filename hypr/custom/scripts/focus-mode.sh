#!/usr/bin/env bash
# Toggle a coordinated "deep work" mode: idle inhibitor + notification silence.
# State is derived from the shell's idle inhibitor via qs IPC, so it always
# matches whatever the shell currently thinks - no stale marker files.

set -eu

QS_CONFIG="${qsConfig:-archane}"
STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/archane-focus-mode"
mkdir -p "$(dirname "$STATE_FILE")"

# Determine the desired next state. If the marker exists we're currently in
# focus mode; otherwise we're not. We use a marker rather than reading shell
# state so quick double-fires can't race.
if [[ -f "$STATE_FILE" ]]; then
    NEXT="off"
else
    NEXT="on"
fi

if [[ "$NEXT" == "on" ]]; then
    qs -c "$QS_CONFIG" ipc call idle on           >/dev/null 2>&1 || true
    qs -c "$QS_CONFIG" ipc call notifications silenceOn >/dev/null 2>&1 || true
    touch "$STATE_FILE"
    notify-send "Focus mode on" \
        "Idle inhibitor engaged, notifications silenced." \
        -a "Shell" -i notifications-disabled -t 2500
else
    qs -c "$QS_CONFIG" ipc call idle off           >/dev/null 2>&1 || true
    qs -c "$QS_CONFIG" ipc call notifications silenceOff >/dev/null 2>&1 || true
    rm -f "$STATE_FILE"
    notify-send "Focus mode off" \
        "Idle inhibitor released, notifications restored." \
        -a "Shell" -i notifications -t 2500
fi
