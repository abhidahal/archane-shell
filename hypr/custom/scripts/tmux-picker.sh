#!/usr/bin/env bash
# Pick a tmux session or window and attach in a new kitty. Uses the QML picker
# via pick.sh (falls back to fuzzel automatically when the shell isn't running).

set -eu

if ! command -v tmux >/dev/null; then
    notify-send "tmux-picker" "tmux is not installed" -a "Shell"; exit 1
fi

DIR="$(dirname "$0")"

# Ensure a tmux server is up so `list-*` returns useful results.
tmux start-server 2>/dev/null || true

# Build label\tvalue lines. Value encodes what to do:
#   session:NAME
#   window:NAME:IDX
#   +new
lines=""
while IFS= read -r s; do
    [[ -n "$s" ]] && lines+="$s  ⟨session⟩"$'\t'"session:$s"$'\n'
done < <(tmux list-sessions -F '#{session_name}' 2>/dev/null || true)

while IFS= read -r w; do
    [[ -n "$w" ]] && lines+="$w"$'\t'"window:$w"$'\n'
done < <(tmux list-windows -a -F '#{session_name}:#{window_index}  #{window_name}' 2>/dev/null || true)

lines+="+  new session…"$'\t'"+new"$'\n'

pick="$(printf '%s' "$lines" | "$DIR/pick.sh" --prompt 'tmux: ')" || exit 0
[[ -z "$pick" ]] && exit 0

case "$pick" in
    session:*)
        session="${pick#session:}"
        exec kitty -1 --detach tmux new-session -A -s "$session"
        ;;
    window:*)
        target="${pick#window:}"
        target="${target%% *}"          # strip window-name suffix
        session="${target%%:*}"
        exec kitty -1 --detach tmux new-session -A -s "$session" \; select-window -t "$target"
        ;;
    +new)
        name="$(printf '' | "$DIR/pick.sh" --prompt 'session name: ' || true)"
        [[ -z "$name" ]] && exit 0
        exec kitty -1 --detach tmux new-session -A -s "$name"
        ;;
esac
