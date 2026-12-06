#!/usr/bin/env bash
# Print the "real" cwd of the currently focused window.
#
# Fast paths:
#   * If focused window class isn't a known terminal → skip the process walk
#     entirely and return $HOME. Browsers/editors have huge process subtrees
#     and no useful cwd, so walking them costs seconds for no benefit.
#   * BFS is depth-limited so pathological subtrees can't stall the shell.
#
# Fallback chain (only for terminals):
#   1. If a tmux client is a descendant of the focused window, use that
#      client's active pane cwd (`pane_current_path`).
#   2. Walk descendants and pick the deepest /proc/PID/cwd that isn't $HOME.
#   3. Window pid's own cwd.
#   4. $HOME.

set -eu

# Class of terminals whose cwd we care about. Extend as needed.
TERMINAL_CLASSES_RE='^(kitty|foot|alacritty|wezterm|konsole|Konsole|gnome-terminal|xterm|uxterm|Terminal|com\.mitchellh\.ghostty|dropdown-term)$'
BFS_MAX_NODES=200

read -r pid klass < <(hyprctl activewindow -j 2>/dev/null \
    | python3 -c 'import sys,json
d=json.load(sys.stdin)
print(d.get("pid",""), d.get("class",""))' 2>/dev/null || echo " ")

# Non-terminal focused → nothing worth walking for.
if [[ -n "$klass" && ! "$klass" =~ $TERMINAL_CLASSES_RE ]]; then
    echo "$HOME"
    exit 0
fi

# Collect up to BFS_MAX_NODES descendants of the window pid (BFS).
collect_descendants() {
    local root_pid="$1"
    local -a queue=("$root_pid")
    pids=("$root_pid")
    while (( ${#queue[@]} > 0 && ${#pids[@]} < BFS_MAX_NODES )); do
        local p="${queue[0]}"; queue=("${queue[@]:1}")
        for c in $(pgrep -P "$p" 2>/dev/null); do
            pids+=("$c"); queue+=("$c")
            (( ${#pids[@]} >= BFS_MAX_NODES )) && break
        done
    done
}

resolve_via_tmux() {
    command -v tmux >/dev/null || return 1
    [[ -n "$pid" ]] || return 1

    local -a pids=()
    collect_descendants "$pid"

    local -A client_session=()
    while IFS='|' read -r cpid csess; do
        [[ -n "$cpid" ]] && client_session["$cpid"]="$csess"
    done < <(tmux list-clients -F '#{client_pid}|#{session_name}' 2>/dev/null)

    for p in "${pids[@]}"; do
        if [[ -n "${client_session[$p]+x}" ]]; then
            local sess="${client_session[$p]}"
            local cwd
            cwd="$(tmux display-message -t "$sess" -p '#{pane_current_path}' 2>/dev/null)"
            [[ -n "$cwd" ]] && { echo "$cwd"; return 0; }
        fi
    done
    return 1
}

# 1. tmux
cwd="$(resolve_via_tmux || true)"
cwd="$(echo -n "$cwd" | tr -d '\n')"

# 2. deepest descendant /proc/pid/cwd (bounded BFS again - reuse the array if
#    tmux path already populated it; else populate now).
if [[ -z "$cwd" && -n "$pid" ]]; then
    pids=()
    collect_descendants "$pid"
    best=""
    for p in "${pids[@]}"; do
        c="$(readlink -f "/proc/$p/cwd" 2>/dev/null || true)"
        if [[ -n "$c" && "$c" != "$HOME" && "$c" != "/" ]]; then best="$c"; fi
    done
    cwd="$best"
fi

# 3. window pid's own cwd
if [[ -z "$cwd" && -n "$pid" ]]; then
    cwd="$(readlink -f "/proc/$pid/cwd" 2>/dev/null || true)"
fi

# 4. fallback
[[ -z "$cwd" ]] && cwd="$HOME"

echo "$cwd"
