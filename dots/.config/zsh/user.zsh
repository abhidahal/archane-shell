#  Startup 
# Commands to execute on startup (before the prompt is shown)
# Check if the interactive shell option is set
if [[ $- == *i* ]]; then
    # This is a good place to load graphic/ascii art, display system information, etc.
    # if command -v pokego >/dev/null; then
    #     pokego --no-title -r 1,3,6
    # elif command -v pokemon-colorscripts >/dev/null; then
    #     pokemon-colorscripts --no-title -r 1,3,6
    # elif command -v fastfetch >/dev/null; then
    #     if do_render "image"; then
    #         fastfetch --logo-type kitty
    #     fi
    # fi
fi

#   Overrides 
# ARCHANE_ZSH_NO_PLUGINS=1 # Set to 1 to disable loading of oh-my-zsh plugins, useful if you want to use your zsh plugins system 
# unset ARCHANE_ZSH_PROMPT # Uncomment to unset/disable loading of prompts from archane and let you load your own prompts
# ARCHANE_ZSH_COMPINIT_CHECK=1 # Set 24 (hours) per compinit security check // lessens startup time
# ARCHANE_ZSH_OMZ_DEFER=1 # Set to 1 to defer loading of oh-my-zsh plugins ONLY if prompt is already loaded

if [[ ${ARCHANE_ZSH_NO_PLUGINS} != "1" ]]; then
    #  OMZ Plugins 
    # manually add your oh-my-zsh plugins here
    plugins=(
        "sudo"
        "vi-mode"
    )
fi