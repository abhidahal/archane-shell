#!/usr/bin/env zsh
#
# Package manager shortcuts: in / un / up / pl / pa / pc / po
#
# These used to be aliases onto an external package-manager dispatcher that no
# longer ships with this config, which left every one of them failing with
# "command not found". They are native zsh functions now - no external
# dispatcher, no Python.
#
#   in  [pkg...]   Install. No args -> fzf multi-select over repos + AUR.
#   un  [pkg...]   Remove (-Rns). No args -> fzf multi-select over installed.
#   up  [args...]  Full system upgrade (-Syu).
#   pl             Browse installed packages; prints the selection.
#   pa             Browse all available packages; prints the selection.
#   pc             Clean the package cache.
#   po             Remove orphaned packages (no-op when there are none).
#
# pl/pa print to stdout, so they compose: `un $(pl)`, `pl | grep -i qt`.
# When stdout is not a TTY they skip fzf and just dump the plain list.
#
# Arch-only by design (paru -> yay -> pacman). The previous implementation carried
# dnf/apt/zypper backends; nothing here runs on those distros.

# Write commands need root unless an AUR helper is doing the privilege
# handling; query commands never do. Kept as two arrays so bare-pacman systems
# don't sudo their way through read-only lookups.
typeset -ga _PM_CMD _PM_QUERY

_pm_init() {
  (( ${#_PM_CMD} )) && return 0

  local bin
  for bin in paru yay; do
    if command -v "$bin" >/dev/null 2>&1; then
      _PM_CMD=("$bin")
      _PM_QUERY=("$bin")
      return 0
    fi
  done

  if command -v pacman >/dev/null 2>&1; then
    _PM_CMD=(sudo pacman)
    _PM_QUERY=(pacman)
    return 0
  fi

  print -u2 "pm: no supported package manager found (need paru, yay or pacman)"
  return 1
}

# Shared picker. Inherits FZF_DEFAULT_OPTS from conf.d/fzf/env.zsh and layers a
# preview pane on top. Echoes the chosen names, one per line.
#   $1 preview command ({1} = highlighted package)
#   $2 prompt
_pm_pick() {
  local preview=$1 prompt=$2
  fzf --multi \
    --prompt="$prompt" \
    --preview="$preview" \
    --preview-window='right,60%,border-left,wrap' \
    --bind='ctrl-/:toggle-preview'
}

# Runs a picker over stdin and stores the result in the _pm_picked array.
# Returns non-zero when the user aborted or picked nothing, so callers can
# simply `|| return 0`.
_pm_select() {
  local preview=$1 prompt=$2
  local selection
  selection=$(_pm_pick "$preview" "$prompt") || return 1
  [[ -n $selection ]] || return 1
  typeset -ga _pm_picked
  _pm_picked=("${(@f)selection}")
  return 0
}

in() {
  _pm_init || return 1

  if (( $# )); then
    "${_PM_CMD[@]}" -S -- "$@"
    return
  fi

  # -Slq from an AUR helper covers repos *and* the AUR (~132k names); from bare
  # pacman it is repos only. Either way an explicit `in <pkg>` still resolves
  # through the full backend, so the AUR stays reachable without a helper list.
  "${_PM_QUERY[@]}" -Slq 2>/dev/null |
    _pm_select "${_PM_QUERY[*]} -Si {1} 2>/dev/null" ' install ' || return 0

  "${_PM_CMD[@]}" -S -- "${_pm_picked[@]}"
}

un() {
  _pm_init || return 1

  if (( $# )); then
    "${_PM_CMD[@]}" -Rns -- "$@"
    return
  fi

  "${_PM_QUERY[@]}" -Qq 2>/dev/null |
    _pm_select "${_PM_QUERY[*]} -Qi {1} 2>/dev/null" ' remove ' || return 0

  "${_PM_CMD[@]}" -Rns -- "${_pm_picked[@]}"
}

up() {
  _pm_init || return 1
  "${_PM_CMD[@]}" -Syu "$@"
}

pl() {
  _pm_init || return 1
  if [[ ! -t 1 ]]; then
    "${_PM_QUERY[@]}" -Qq 2>/dev/null
    return
  fi
  "${_PM_QUERY[@]}" -Qq 2>/dev/null |
    _pm_select "${_PM_QUERY[*]} -Qi {1} 2>/dev/null" ' installed ' || return 0
  print -l -- "${_pm_picked[@]}"
}

pa() {
  _pm_init || return 1
  if [[ ! -t 1 ]]; then
    "${_PM_QUERY[@]}" -Slq 2>/dev/null
    return
  fi
  "${_PM_QUERY[@]}" -Slq 2>/dev/null |
    _pm_select "${_PM_QUERY[*]} -Si {1} 2>/dev/null" ' available ' || return 0
  print -l -- "${_pm_picked[@]}"
}

pc() {
  _pm_init || return 1
  "${_PM_CMD[@]}" -Sc "$@"
}

po() {
  _pm_init || return 1

  local -a orphans
  orphans=("${(@f)$("${_PM_QUERY[@]}" -Qtdq 2>/dev/null)}")
  orphans=(${orphans:#})  # drop the empty element a blank result leaves behind

  # The old `yay -Qtdq | yay -Rns -` errored out on a clean system, because
  # -Rns with empty stdin is a usage error rather than a no-op.
  if (( ! ${#orphans} )); then
    print "No orphaned packages."
    return 0
  fi

  print "Orphaned packages (${#orphans}):"
  print -l -- "  ${^orphans}"
  "${_PM_CMD[@]}" -Rns -- "${orphans[@]}"
}

# --- completion -------------------------------------------------------------
# `un` completes from installed packages, `in` from everything available.
_pm_complete_installed() {
  local -a pkgs
  pkgs=(${(f)"$(pacman -Qq 2>/dev/null)"})
  compadd -a pkgs
}

_pm_complete_available() {
  local -a pkgs
  pkgs=(${(f)"$(pacman -Slq 2>/dev/null)"})
  compadd -a pkgs
}

if (( $+functions[compdef] )); then
  compdef _pm_complete_installed un
  compdef _pm_complete_available in
fi
