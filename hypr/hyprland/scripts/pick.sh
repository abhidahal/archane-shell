#!/usr/bin/env bash
# Unified picker: reads `label\tvalue` lines from stdin (or just `label`),
# prints the chosen value to stdout, exits 1 on cancel.
#
# Preferred UI: Quickshell QML picker via IPC. Falls back to fuzzel --dmenu
# when the shell isn't running (e.g. during shell restart).
#
# Usage:
#   printf 'first\nsecond\n' | pick.sh --prompt 'choose: '
#   printf 'label\tvalue1\nother\tvalue2\n' | pick.sh --prompt 'choose: '

set -eu

PROMPT="> "
while [[ $# -gt 0 ]]; do
    case "$1" in
        --prompt) PROMPT="$2"; shift 2 ;;
        -p)       PROMPT="$2"; shift 2 ;;
        --)       shift; break ;;
        *)        break ;;
    esac
done

# Read items into parallel arrays.
labels=()
values=()
while IFS=$'\t' read -r label value; do
    [[ -z "$label" ]] && continue
    labels+=("$label")
    values+=("${value:-$label}")
done

if (( ${#labels[@]} == 0 )); then exit 1; fi

# Are we alive-and-well in Quickshell?
if qs -c archane ipc call TEST_ALIVE >/dev/null 2>&1; then
    fifo="$(mktemp -u "${TMPDIR:-/tmp}/qs-picker.XXXXXX.fifo")"
    req="$(mktemp   "${TMPDIR:-/tmp}/qs-picker.XXXXXX.json")"
    labels_file="$(mktemp "${TMPDIR:-/tmp}/qs-picker.XXXXXX.labels")"
    values_file="$(mktemp "${TMPDIR:-/tmp}/qs-picker.XXXXXX.values")"
    mkfifo -m 600 "$fifo"
    trap 'rm -f "$req" "$fifo" "$labels_file" "$values_file"' EXIT

    # Write items to files rather than env vars: with thousands of entries the
    # env-var approach hits ARG_MAX on execve and python fails to launch.
    printf '%s\n' "${labels[@]}" > "$labels_file"
    printf '%s\n' "${values[@]}" > "$values_file"

    python3 -c '
import json, sys
prompt, fifo, labels_file, values_file = sys.argv[1:5]
with open(labels_file) as f: labels = f.read().splitlines()
with open(values_file) as f: values = f.read().splitlines()
items = [{"label": l, "value": v} for l, v in zip(labels, values)]
json.dump({"prompt": prompt, "items": items, "fifo": fifo}, sys.stdout)
' "$PROMPT" "$fifo" "$labels_file" "$values_file" > "$req"

    # Fire the picker (returns immediately; the panel is async). If the shell
    # has no picker handler (e.g. a shell without the notch picker), fall
    # through to fuzzel instead of blocking on a fifo nobody will write.
    # `qs ipc call` exits 0 even for a missing target, so check its output.
    # "unavailable" = the shell has no notch to show the picker in.
    ipc_out="$(qs -c archane ipc call picker open "$req" 2>&1)" || ipc_out="unreachable"
    if [[ "$ipc_out" != *"not found"* && "$ipc_out" != "unreachable" && "$ipc_out" != *"unavailable"* ]]; then
        # Block until QML writes our answer (or an empty line on cancel).
        # Timeout after 5 min so a stuck script doesn't hang forever.
        if pick="$(timeout 300 cat "$fifo" 2>/dev/null)"; then
            pick="${pick%$'\n'}"
            [[ -z "$pick" ]] && exit 1
            printf '%s\n' "$pick"
            exit 0
        else
            exit 1
        fi
    fi
fi

# --- Fallback: fuzzel (only reachable when Quickshell isn't running) --------
if ! command -v fuzzel >/dev/null; then
    notify-send "pick.sh" "Neither Quickshell nor fuzzel is available." -a Shell
    exit 1
fi

# fuzzel returns the label; map it back to the value.
pick_label="$(printf '%s\n' "${labels[@]}" \
    | fuzzel --dmenu --prompt="$PROMPT" --match-mode=fzf)" || exit 1
[[ -z "$pick_label" ]] && exit 1
for i in "${!labels[@]}"; do
    if [[ "${labels[$i]}" == "$pick_label" ]]; then
        printf '%s\n' "${values[$i]}"
        exit 0
    fi
done
exit 1
