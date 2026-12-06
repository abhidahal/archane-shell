#!/usr/bin/env zsh

if [ ! -d "$ZDOTDIR/conf.d/fzf/functions" ]; then
    echo "Error: Could not source $ZDOTDIR/conf.d/fzf/functions"
    return 1
else
    export PATH="$ZDOTDIR/conf.d/fzf/functions":$PATH
fi


