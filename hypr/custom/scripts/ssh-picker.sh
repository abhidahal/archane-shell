#!/usr/bin/env bash
# Pick a host from ~/.ssh/config and open ssh in a new kitty.
set -eu

DIR="$(dirname "$0")"
CFG="${HOME}/.ssh/config"
if [[ ! -r "$CFG" ]]; then
    notify-send "ssh-picker" "$CFG not readable" -a "Shell"; exit 1
fi

mapfile -t hosts < <(
    awk 'tolower($1)=="host" {
        for (i=2; i<=NF; i++) {
            h=$i
            if (h ~ /[*?!]/) continue
            print h
        }
    }' "$CFG" | sort -u
)

if (( ${#hosts[@]} == 0 )); then
    notify-send "ssh-picker" "No concrete Host entries in $CFG" -a "Shell"; exit 1
fi

pick="$(printf '%s\n' "${hosts[@]}" | "$DIR/pick.sh" --prompt 'ssh: ')" || exit 0
[[ -z "$pick" ]] && exit 0

title="ssh $pick"
# Sanitize host into a legal tmux session name (no dots or colons).
session="$(printf 'ssh-%s' "$pick" | tr './:' '---')"

if command -v tmux >/dev/null; then
    exec kitty -1 --detach --title "$title" \
        tmux new-session -A -s "$session" "ssh $pick"
else
    exec kitty -1 --detach --title "$title" ssh "$pick"
fi
