# My own binds manually copy if you want to use them

bindkey "^[[1;5C" forward-char
bindkey "^[[1;5D" backward-char
bindkey "^[[5C" forward-char
bindkey "^[[5D" backward-char
bindkey "^[OC" forward-char
bindkey "^[OD" backward-char

autoload -Uz edit-command-line
zle -N edit-command-line
bindkey -M vicmd v edit-command-line

#undo binds o
bindkey "^u" undo

# chpwd(){
#    ls
#  }
