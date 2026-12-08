#!/usr/bin/env bash
# Open a repo in a kitty + tmux session (default "Base"), jumping to its
# directory via zoxide, optionally running a command in the window.
# Mirrors the user's TERMINAL/TERMINALCODE Hypr setup.
#
# Usage: open-in-tmux.sh <session> <zoxide-query> [fallback-query] [window-name] [command]
set -u

session="${1:-Base}"
query="${2:-}"
fallback="${3:-}"
winname_in="${4:-}"
cmd="${5:-}"

resolve() {
  [ -n "${1:-}" ] || return 1
  command -v zoxide >/dev/null 2>&1 || return 1
  local d
  d="$(zoxide query -- "$1" 2>/dev/null)" || return 1
  [ -n "$d" ] && [ -d "$d" ] && printf '%s' "$d"
}

dir="$(resolve "$query")"
[ -z "${dir:-}" ] && dir="$(resolve "$fallback")"
[ -z "${dir:-}" ] && dir="$HOME"

# tmux window name: sanitize (':' '.' '#' confuse tmux target syntax).
raw_name="${winname_in:-$query}"
name="$(printf '%s' "${raw_name:-repo}" | tr -c 'A-Za-z0-9_-' '_')"
[ -n "$name" ] || name="repo"

if tmux has-session -t "$session" 2>/dev/null; then
  if tmux list-windows -t "$session" -F '#W' 2>/dev/null | grep -qx "$name"; then
    tmux select-window -t "${session}:${name}"            # reuse existing window
  else
    tmux new-window -t "$session" -c "$dir" -n "$name"    # opens + selects
  fi
else
  tmux new-session -d -s "$session" -c "$dir" -n "$name"
fi

# Optionally run a command in that window's shell (e.g. `gh pr checkout N`).
if [ -n "$cmd" ]; then
  tmux send-keys -t "${session}:${name}" "$cmd" Enter
fi

# Surface a kitty attached to the session (same logic as the TERMINAL env var).
if hyprctl clients 2>/dev/null | grep -qi "class: kitty"; then
  hyprctl dispatch movetoworkspace "current,class:^kitty$" >/dev/null 2>&1
  hyprctl dispatch focuswindow "class:^kitty$" >/dev/null 2>&1
else
  kitty -1 sh -c "tmux new-session -A -s ${session}" >/dev/null 2>&1 &
fi
