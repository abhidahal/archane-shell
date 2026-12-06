#!/usr/bin/env bash

fzf --tmux 80%,100%,border-native --ansi \
  --reverse \
  --info inline \
  --header-lines 4 \
  --header "$(printf '\n  PRs from current repo\n')" \
  --preview 'if [[ -n {1} ]]; then GH_FORCE_TTY=$FZF_PREVIEW_COLUMNS gh pr view --comments {1}; else echo "No PR selected"; fi' \
  --preview-window 'up,border-down,60%' \
  --bind 'start:reload:GH_FORCE_TTY=95% gh pr list --limit 1000' \
  --bind 'change:reload:GH_FORCE_TTY=95% gh pr list --limit 1000' \
  --bind 'zero:transform:echo "No pull requests found"' \
  --bind 'ctrl-o:execute-silent:gh pr view --web {1}' \
  --bind 'ctrl-f:execute:gh pr view {1} | sed "s/\r//g" | ${EDITOR:-vim} - +"setf markdown"' \
  --bind 'enter:become:gh pr checkout {1}' \
  --footer 'Enter = checkout • Ctrl-O = open in browser • Ctrl-F = view in editor' \
  --delimiter ' ' \
  "$@"
