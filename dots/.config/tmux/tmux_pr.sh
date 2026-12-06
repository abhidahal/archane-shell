#!/bin/bash
REPO_DIR="$1"
CACHE_FILE="/tmp/tmux_pr_$(echo "$REPO_DIR" | md5sum | cut -d' ' -f1).cache"

# Return cached value immediately (fast)
if [ -f "$CACHE_FILE" ]; then
  cat "$CACHE_FILE"
fi

# Refresh cache in background if it's older than 30 seconds
if [ ! -f "$CACHE_FILE" ] || [ "$(find "$CACHE_FILE" -mmin +0.5 2>/dev/null)" ]; then
  (
    cd "$REPO_DIR" 2>/dev/null || exit
    git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
      echo -n >"$CACHE_FILE"
      exit
    }
    PR=$(gh pr view --json number -q '.number' 2>/dev/null | cat)
    if [ -n "$PR" ]; then
      echo -n "#$PR" >"$CACHE_FILE"
    else
      echo -n >"$CACHE_FILE"
    fi
  ) &
fi
