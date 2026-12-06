# Completion for appimage-install - installs an AppImage as a desktop app.
#
# Sourced by _load_completions (conf.d/archane/terminal.zsh), which globs
# completions/*.zsh. Deliberately NOT an fpath-style `_appimage-install` file:
# _load_compinit runs once before $ZDOTDIR/completions is added to fpath, and
# the second call uses `compinit -C`, which reuses the dump without scanning
# for new functions - so autoloaded completions here would never register.

# Installed app ids, described with their human-readable names.
_appimage-install_installed() {
  local dir="${XDG_DATA_HOME:-$HOME/.local/share}/appimage-install"
  local -a ids
  local m id name

  for m in $dir/*.manifest(N); do
    id=${m:t:r}
    name=${"$(sed -n 's/^name=//p' -- $m 2>/dev/null)"%%$'\n'*}
    if [[ -n $name && $name != $id ]]; then
      ids+=( "${id}:${name//:/\\:}" )
    else
      ids+=( "$id" )
    fi
  done

  if (( ${#ids} )); then
    _describe -t installed 'installed AppImage' ids
  else
    _message 'no AppImages installed'
  fi
}

# Prefer AppImages, but fall back to all files so an oddly-named one is reachable.
_appimage-install_files() {
  _alternative \
    'appimages:AppImage:_files -g "*.[Aa]pp[Ii]mage(-.)"' \
    'files:file:_files'
}

_appimage-install() {
  _arguments -s -S \
    '(- *)'{-h,--help}'[show help]' \
    '(- *)'{-l,--list}'[list installed AppImages]' \
    '(- *)'{-u,--uninstall}'[remove an installed AppImage and all its files]:installed app:_appimage-install_installed' \
    '(-n --name)'{-n,--name}'[override the application name and id]:name:' \
    '(-i --icon)'{-i,--icon}'[use this image as the icon]:icon file:_files -g "*.(#i)(png|svg|xpm|jpg|jpeg)(-.)"' \
    '(-k --keep)'{-k,--keep}'[copy the AppImage instead of moving it]' \
    '1:AppImage:_appimage-install_files'
}

(( $+functions[compdef] )) && compdef _appimage-install appimage-install
