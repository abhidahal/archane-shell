#!/usr/bin/env bash
# Usage: pr-by.fzf [--limit=N] <github-username> [extra-fzf-args...]
# Example: pr-by.fzf --limit=100 samrat
#          pr-by.fzf octocat

set -euo pipefail

LIMIT=50
if [[ "${1:-}" =~ ^--limit=([0-9]+)$ ]]; then
  LIMIT="${BASH_REMATCH[1]}"
  shift
fi

AUTHOR="${1:-}"
if [[ -z "$AUTHOR" ]]; then
  echo "Error: GitHub username required" >&2
  echo "Usage: $0 [--limit=N] <username>" >&2
  exit 1
fi
shift

# Use JSON + structured output for reliability
fzf --tmux 80%,100%,border-native --ansi \
  --reverse \
  --info inline-right \
  --prompt "PRs by @$AUTHOR > " \
  --header $'  Pull Requests by '"$AUTHOR"$'\n  (preview shows comments)\n' \
  --preview '
    if [[ -z {2} ]]; then
      echo "No PR selected"
    else
      echo -e "\033[1;36mPR #{2}  •  {3}\033[0m"
      echo "──────────────────────────────────────────────────────"
      GH_FORCE_TTY=$FZF_PREVIEW_COLUMNS gh pr view --repo {1} {2} --comments \
        | sed "/^title:/d; /^body:/d" \
        | sed "/^$/d" \
        | grep -v "^[[:space:]]*$"
    fi' \
  --preview-window 'up,65%,border-bottom' \
  --bind "start:reload:echo Loading pull requests by @$AUTHOR...; sleep 0.3; GH_FORCE_TTY=95% gh search prs --author $AUTHOR --limit $LIMIT --json repository,number,title --jq '.[] | \"\(.repository.nameWithOwner)\t\(.number)\t\(.title)\"'" \
  --bind 'zero:transform:change-header(No pull requests found for @'"$AUTHOR"')+change-prompt(> )' \
  --bind 'enter:become:gh pr checkout --repo {1} {2}' \
  --bind 'ctrl-o:execute-silent:gh pr view --web --repo {1} {2}' \
  --bind 'ctrl-v:execute:gh pr view --repo {1} {2} --comments | ${EDITOR:-vim} - +"setf markdown"' \
  --bind 'ctrl-y:execute-silent:echo {2} | pbcopy || echo {2} | xclip -sel clip || echo {2} | wl-copy; echo "Copied PR #{2} to clipboard"' \
  --delimiter '\t' \
  --with-nth '..-1' \
  --nth '3..' \
  --footer $'  ↑↓ select  •  Enter = checkout  •  Ctrl-O = browser  •  Ctrl-V = view comments  •  Ctrl-Y = copy PR#' \
  "$@"
