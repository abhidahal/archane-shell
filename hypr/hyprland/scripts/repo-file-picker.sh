#!/usr/bin/env bash
# Pick a tracked/untracked file inside the git repo of the focused window
# (tmux-aware cwd resolution), open it in a running GUI editor or in $EDITOR.

set -eu

DIR="$(dirname "$0")"

if ! command -v git >/dev/null; then
    notify-send "repo-file-picker" "git not installed" -a "Shell"; exit 1
fi

cwd="$("$DIR/get-focused-cwd.sh")"
root="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || true)"

if [[ -n "$root" ]]; then
    # Inside a git worktree: tracked + untracked files, respecting .gitignore.
    files="$(git -C "$root" ls-files --cached --others --exclude-standard)"
    prompt="$(basename "$root"): "
else
    # Fallback: browse ~. Restrict to source-code / config / doc extensions so
    # the picker gets a usable list (an unfiltered ~ walk finds ~500k files
    # dominated by cache junk). Skip hidden dirs entirely.
    root="$HOME"
    exts=(md qml py sh bash zsh fish ts tsx js jsx json toml yml yaml
          rs go conf ini txt css html vue svelte c h cpp hpp
          lua rb java kt sql env dockerfile mk)
    if command -v fd >/dev/null; then
        fd_exts=(); for e in "${exts[@]}"; do fd_exts+=(-e "$e"); done
        files="$(cd "$root" && fd --type f \
            --exclude node_modules --exclude .cache --exclude target \
            --exclude .venv --exclude .npm --exclude .cargo --exclude .git \
            --exclude Cache --exclude .var --exclude .local/share/Trash \
            --exclude '*.min.js' --exclude '*.min.css' \
            "${fd_exts[@]}" 2>/dev/null | head -3000)"
    else
        find_exts=("(")
        for i in "${!exts[@]}"; do
            find_exts+=(-name "*.${exts[$i]}")
            (( i < ${#exts[@]} - 1 )) && find_exts+=(-o)
        done
        find_exts+=(")")
        files="$(cd "$root" && find . -maxdepth 6 -type f \
            "${find_exts[@]}" \
            -not -path './.*' \
            -not -path '*/node_modules/*' \
            -not -path '*/target/*' \
            -not -path '*/.venv/*' 2>/dev/null | sed 's|^\./||' | head -3000)"
    fi
    if [[ -z "$files" ]]; then
        notify-send "repo-file-picker" "No files found under $root" -a "Shell"; exit 1
    fi
    prompt="~ (no repo detected): "
fi

pick="$(printf '%s\n' "$files" | "$DIR/pick.sh" --prompt "$prompt")" || exit 0
[[ -z "$pick" ]] && exit 0

# --- Open the file in $EDITOR, preferring the shared tmux Base session -------
edcmd="${EDITOR:-nvim}"
title="$(basename "$root"): $pick"

if command -v tmux >/dev/null && tmux has-session -t Base 2>/dev/null; then
    exec kitty -1 --detach --title "$title" \
        tmux new-window -t Base -n "$(basename "$pick")" -c "$root" "$edcmd" "$pick"
else
    exec kitty -1 --detach --title "$title" --directory "$root" "$edcmd" "$pick"
fi
