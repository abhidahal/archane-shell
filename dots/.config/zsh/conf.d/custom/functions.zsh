#!/usr/bin/env zsh

function showAliases() { # Display all aliases
  search_type=("all" "aliases" "functions" "kitty" "hyprland")
  menu=$(printf "%s\n" "${search_type[@]}" | fzf --height=~51% --layout=reverse --border --exit-0)

  if [ -z "$menu" ]; then
    formated_output \ "error" "No selection made" 1
    return
  fi

  case $menu in
  "aliases")
    echo -e "${_Cyan}Aliases \n" &&
      grep -E '^#|^alias ' $HOME/.config/zsh/conf.d/custom/aliases.zsh | sed -n -e '/^#/ {h; d}' -e '/^alias/ {G; s/^alias \([^=]*\)=.*\n# \(.*\)/\1\t\2/;p}'
    ;;
  "functions")
    echo -e "${_Blue}Functions \n" &&
      grep -E "^function " $HOME/.config/zsh/conf.d/custom/functions.zsh | sed -E 's/function ([^()]+)\(\) \{ *#(.*)/\1\t\2/;s/function ([^()]+)\(\) \{/\1\tNo comment/'
    ;;
  "kitty")
    echo -e "\n${_Green}Kitty" &&
      awk '
  BEGIN { ignore = 0 }

  /^#/ {
    comment = substr($0, 2)
    gsub(/^[[:space:]]+/, "", comment)  # Remove leading whitespace from the comment
    ignore = 1
    next
  }

  /^map/ && ignore {
    split($0, fields, "map ")
    keybinding = fields[2]
    split(keybinding, parts, " ")  # Split by space to remove extra middle word
    keybinding = parts[1]
    gsub(/^[[:space:]]+/, "", keybinding)
    print keybinding "\t" comment
    ignore = 0
  }
' ~/.config/kitty/kitty.conf
    ;;
  "hyprland")
    # Keybind cheatsheet is served by the Quickshell panel (SUPER + /).
    qs -c "${qsConfig:-archane}" ipc call TEST_ALIVE ping >/dev/null 2>&1 &&
      hyprctl dispatch global "quickshell:cheatsheetToggle"
    ;;
  "all")
    fzf-aliases-functions
    ;;

  esac
}

function mkcd() { # Create a new directory and change to it
  if [ $# -eq 0 ]; then
    formated_output \ "error" "Directory field can't be empty" 1 \ "info" "mkcd <directory>" 0
    return
  fi
  mkdir -p "$1" && cd "$1" || exit
}

function mvdoc() { # Move or copy files to Documents
  local dest="$HOME/Documents"
  local copy_mode=false

  # Parse flag
  if [ "$1" = "-c" ]; then
    copy_mode=true
    shift
  fi

  # No files provided
  if [ $# -eq 0 ]; then
    formated_output "error" "Files field can't be empty" 1 \
                    "info" "mvdoc [-c] <file...>" 0
    return 1
  fi

  # Perform operation
  if $copy_mode; then
    cp -r "$@" "$dest"
  else
    mv "$@" "$dest"
  fi
}

function cdls() { # Change directory and list files
  local DIR="${1:-$HOME}"

  if [[ -d "$DIR" ]]; then
    cd "$DIR" && exa
  else
    formated_output \ "error" "Directory $DIR does not exist." 1
  fi
}

function s() { # Search for keywords in the browser flags : -q for queried search, -l for site links
  if [ -z "$1" ]; then
    formated_output \ "error" "Search keyword cannot be empty" 1 \ "info" "s [options] <keyword>" 0
    return 1
  fi

  KEYWORD="$2"

  for arg in "$@"; do
    if [[ "$arg" == "--help" ]] || [[ "$arg" == "-h" ]]; then
      help_display \ "usage" "[-q] [-l] [-h | --help]" \ "-q" "Generate Queries" \ "-l" "Get Website Links"
      return
    fi
    if [ "$arg" = "-q" ] && [ "$arg" = "-l" ]; then
      formated_output \ "error" "Invalid options" 1
    fi

    if [ "$arg" = "-q" ]; then
      RESULTS=$(curl "https://www.google.com/complete/search?q=${KEYWORD// /}&cp=5&client=gws-wiz&xssi=t&gs_pcrt=undefined&hl=ne&authuser=0&psi=kkHlZunzJI6R4-EPwcuT0Qs.1726300563282&dpr=1" |
        tail -n +2 |
        jq -r '.[0][][0]')

      if [ -z "$RESULTS" ]; then
        printf "\e[31mNo related topics found for '%s'\n\e[0m" "$KEYWORD"
        return 1
      fi

      SELECTED=$(echo "$RESULTS" | fzf --prompt=" Select Keyword ${FZF_PROMPT_SEPERATOR}")

      if [ -n "$SELECTED" ]; then
        $_BROWSER --new-tab "${_ENGINEQUERY}${SELECTED// /+}" &
      else
        printf "\e[31mNo selection made\n\e[0m"
      fi
    fi
    if [ "$arg" = "-l" ]; then
      SEARCH_URL="https://api.duckduckgo.com/?q=${KEYWORD// /+}&format=json&no_html=1"

      RESULTS=$(curl -s "$SEARCH_URL" | jq -r '.Results[].FirstURL, .RelatedTopics[].FirstURL' | head -n 10)

      if [ -z "$RESULTS" ]; then
        formated_output \ "error" "No related topics found for $KEYWORD" 1
        return 1
      fi

      SELECTED=$(echo "$RESULTS" | fzf --prompt=" Select Link ${FZF_PROMPT_SEPERATOR}")

      if [ -n "$SELECTED" ]; then
        $_BROWSER --new-tab "${SELECTED}" &
      else
        formated_output \ "error" "No selection made" 1
      fi
    fi

  done
  if [ $# -eq 1 ]; then
    $_BROWSER --new-tab "${_ENGINEQUERY}${1// /+}" &
  fi

}

function get() { # Search the output of a command and copy it to the clipboard

  if [ $# -lt 1 ]; then
    formated_output \ "error" "Command cannot be empty" 1 \ "info" "get <command> ~<searchword>" 0
    return
  fi
  if [ $# -eq 1 ]; then
    COMMAND="$*"
    (eval "$COMMAND" | fzf | wl-copy)
    return
  fi
  if [ "$#" -eq 2 ]; then
    COMMAND="$1"
    SEARCHWORD="$2"
    (eval "$COMMAND" | grep "$SEARCHWORD" | fzf | wl-copy)
    return
  fi
}

function cpi() { # Copy files from source to destination
  if [ "$#" -ne 2 ]; then
    formated_output \ "error" "Command cannot be empty" 1 \ "info" "cpi <Destination> <Source>" 0
    return
  fi
  DESTINATION="$1"
  SOURCE="$2"
  cp -r "$SOURCE" "$DESTINATION"
}

function vvv() { # Open any files from root in neovvm
  local filepath

  for arg in "$@"; do
    case $arg in
    "-h" | "--help")
      help_display \ "usage" "[-H] [-h | --help]" \ "-H" "Include hidden files"
      return
      ;;
    "-H")
      filepath=$(fd -H -t f . "${HOME}" | fzf --prompt=" ${FZF_PROMPT_SEPERATOR}" --preview="bat --color=always {}")
      ;;
    *)
      formated_output \ "error" "Invalid parameter" 1
      help_display \ "usage" "[-H] [-h | --help]" \ "-H" "Include hidden files"
      return
      ;;
    esac
  done

  if [ $# -eq 0 ]; then
    filepath=$(fd -t f . "${HOME}" | fzf --prompt=" ${FZF_PROMPT_SEPERATOR}" --preview="bat --color=always {}")
  fi

  if [ -z "${filepath}" ]; then
    return
  fi
  z "$(dirname "$filepath")"
  v "${filepath}"
}

function qrwifi() { # Generate QR code for conneted wifi
  local SSID
  local PASS

  for arg in "$@"; do
    case $arg in
    "-h" | "--help")
      help_display \ "usage" "[-s | --show] [--debug] [-h | --help]" \ "--show" "Show Password and text" \ "--debug" "Show QR code text"
      return
      ;;
    *)
      formated_output \ "error" "Invalid parameter" 1
      help_display \ "usage" "[-s | --show] [--debug] [-h | --help]" \ "--show" "Show Password and text" \ "--debug" "Show QR code text"
      return
      ;;
    esac
  done

  echo "Scanning for available networks..."
  SSID=$(nmcli -t -f active,ssid dev wifi | awk -F':' '/^yes/ {print $2}')
  PASS=$(sudo grep -r '^psk=' /etc/NetworkManager/system-connections/ | grep -w "$SSID" | awk -F'=' '{print $2}')

  qr "$(printf "WIFI:T:WPA;S:%s;P:%s;H:;;" "$SSID" "$PASS")"

  for arg in "$@"; do
    case $arg in
    "--show" | "-s")
      printf "${_Blue}%s$SSID${_ColorOff}\n" "SSID:"
      printf "${_Purple}%s$PASS${_ColorOff}\n" "PASSWORD:"
      ;;
    "--debug")
      echo "WIFI:T:WPA;S:${_Blue}$SSID${_ColorOff};P:${_Purple}%s$PASS${_ColorOff};H:;;"
      ;;
    esac
  done

}

function tnew() { # Create a new tmux session
  tmux new -s "$(basename "$PWD")"
}

function tt() { # List and attach to tmux session
  local show_fzf=false
  local option="Default"

  zl() {
    local zoxide_dir
    zoxide_dir=$(zoxide query -l | fzf)
    if [ -n "$zoxide_dir" ]; then
      tmux new-session -s "$(basename "$zoxide_dir")" -c "$zoxide_dir"
    fi
  }

  display_help() {
    help_display \ "usage" "[-a] [-l] [-c] [-z] [-f]" \ "-a" "Show tmux session with zoxide list" \ "-l" "List and attach to existing session" \ "-c" "New session in current directory" \ "-z" "List and attach to zoxide directory" \ "-f" "Show fzf menu"
  }

  while getopts "clzafh" flag; do
    case "$flag" in
    a) option="Default" ;;
    c) option="Current Directory" ;;
    l) option="Open Session" ;;
    z) option="Zoxide List" ;;
    f) show_fzf=true ;;
    h)
      display_help
      return 1
      ;;
    *)

      formated_output \ "error" "Invalid options" 1
      display_help
      return 1
      ;;
    esac
  done

  if $show_fzf; then
    local options=("Default" "Open Session" "Current Directory" "Zoxide List")
    option=$(printf '%s\n' "${options[@]}" | fzf --prompt="Select an option: ")
  fi

  case $option in
  "Default")
    local tmux_sessions
    local selected_session
    local zoxide_list
    local combined_list

    tmux_sessions=$(tmux ls 2>/dev/null | awk -F: '{print "Session : " $1}')
    zoxide_list=$(zoxide query -l)
    combined_list=$(printf "%s\n%s" "$tmux_sessions" "$zoxide_list")

    selected_session=$(echo "$combined_list" | fzf --multi)
    if [ -n "$selected_session" ]; then
      if [[ "$selected_session" == Session\ :\ * ]]; then
        tmux attach-session -t "${selected_session#Session : }"
      else
        tmux new-session -s "$(basename "$selected_session")" -c "$selected_session"
      fi
    fi
    ;;
  "Current Directory")
    tnew
    ;;
  "Zoxide List")
    zl
    ;;
  esac
}

function ipaddr() { # Display device and public IP address
  if [ $# -lt 1 ]; then
    echo "Device IPv4 IP:"
    ip -4 addr | awk '/inet/ {print $2}' | head -n 2 | tail -n 1
    echo -e "\nDevice IPv6 IP:"
    ip -6 addr | awk '/inet6/ {print $2}' | head -n 2 | tail -n 1
    echo -e "\nNetwork Public IP:"
    curl -s 'http://checkip.dyndns.org' | awk -F':' '/IP Address/ {print $2}' | awk -F'<' '{print $1}'
    return
  fi

  # Display error message if parameters are passed
  echo -e "\e[31mInvalid parameters\n\e[0mno parameters required"
}

transfer() { # WIP: file sharing server 
  local src_file=""
  local dest_dir="$HOME/transfer/view"
  local text_content=""
  local html_file="$HOME/transfer/view/message.html"

  while [[ $# -gt 0 ]]; do
    case "$1" in
    -t)
      shift
      text_content="$1"
      ;;
    *)
      src_file="$1"
      ;;
    esac
    shift
  done

  rm -rf "$dest_dir"*
  mkdir -p "$dest_dir"

  if [[ -n "$text_content" ]]; then
    echo "<html><body><pre>${text_content}</pre></body></html>" >"$html_file"
  elif [[ -n "$src_file" ]]; then
    cp "$src_file" "$dest_dir/"
  fi
}

clean_cache(){ # clean pacman cache
  sudo pacman -Sc
  sudo pacman -Scc
  paccache -rk1
  pacman -Qtdq
  # sudo pacman -S ncdu
  sudo du -sh /* 2>/dev/null | sort -rh | head -20
  # Clean pacman cache (keep last 2 versions)
  sudo paccache -rk2
  # Remove all uninstalled package cache
  sudo paccache -ruk0
  # Full pacman cache clean (aggressive)
  sudo pacman -Sc
  # Remove orphaned packages
  sudo pacman -Rns $(pacman -Qtdq)
  # Find large files
  sudo find / -xdev -size +100M 2>/dev/null | sort -rh
  # Check journal logs size
  sudo journalctl --disk-usage
  # Vacuum journal logs (keep last 200MB)
  sudo journalctl --vacuum-size=200M
  # Check AUR helper cache (if using yay)
  yay -Sc
  flatpak uninstall --unused
  # ncdu # for listing files with sizes
  # df -h # for disk information 
}

clean_docker (){  # for stoping and clearing docker cache 
  docker kill $(docker ps -q)
  docker_clean_ps
  docker rmi $(docker images -a -q)
  # for better storage, store docker storage to /home insted of /var/lib
  # sudo mv /var/lib/docker ~/.local/docker_storage
  # sudo ln -sf /var/lib/docker ~/.local/docker_storage
}

docker_migrate(){ # migrate docker to home
  sudo systemctl stop docker
  sudo rsync -a /var/lib/docker/ $HOME/.local/docker_storage
  sudo mkdir -p /etc/docker
  echo '{ "data-root": "$HOME/.local/docker_storage" }' | sudo tee /etc/docker/daemon.json
  sudo systemctl restart docker
  docker info | grep "Docker Root Dir"
}

downloadOrganiser() {
  # Usage: downloadOrganiser [-n] [-y] [-d]
  #   -n  dry-run (show what would be moved)
  #   -y  auto-confirm (no prompt)
  #   -d  debug mode (show more info)

  local dry_run=0 confirm=1 debug=0

  while getopts ':nyd' opt; do
    case $opt in
      n) dry_run=1 ;;
      y) confirm=0 ;;
      d) debug=1 ;;
      \?)
        print -P "%F{red}Unknown option: -$OPTARG%f"
        return 1
        ;;
    esac
  done

  # ---------------------------------------------------------
  # Define directories and their extensions
  # ---------------------------------------------------------

  typeset -A dirs=(
    HTML       "html5 html htm xhtml"
    Images     "jpeg jpg tiff gif bmp png bpg svg heif psd webp heic ico avif"
    Videos     "avi flv wmv mov mp4 webm vob mng qt mpg mpeg 3gp"
    Document   "oxps epub pages docx doc fdf ods odt pwi xsn xps dotx docm dox rvg rtf rtfd wpd xls xlsx ppt pptx csv md eml"
    Compressed "a ar cpio iso tar gz rz 7z dmg rar xar zip zst deb"
    Audio      "aac aa dvf m4a m4b m4p mp3 msv ogg oga raw vox wav wma"
    Text       "txt in out xml"
    Pdf        "pdf"
    Programs   "exe msi"
    Json       "json"
    Bash       "sh"
    Python     "py"
    Keys       "pem gpg ovpn"
    AppImage   "appimage"
  )

  # ---------------------------------------------------------
  # Build extension → directory mapping
  # ---------------------------------------------------------

  typeset -A ext_to_dir

  for category in "${(@k)dirs}"; do
    for ext in ${=dirs[$category]}; do
      ext=${ext:l}
      ext_to_dir[$ext]=$category
    done
  done

  # ---------------------------------------------------------
  # Go to Downloads
  # ---------------------------------------------------------

  cd ~/Downloads || {
    print -P "%F{red}Cannot cd to ~/Downloads%f"
    return 1
  }

  local moved=0
  local folders_moved=0
  local unknown_moved=0

  local folders_target="Folders"
  local unknown_target="Unknown"

  # ---------------------------------------------------------
  # Build list of folders managed by the organizer
  # ---------------------------------------------------------

  typeset -A sorted_dirs

  for category in "${(@k)dirs}"; do
    sorted_dirs[$category]=1
  done

  # These are also managed directories
  sorted_dirs[$folders_target]=1
  sorted_dirs[$unknown_target]=1

  # ---------------------------------------------------------
  # Organize files
  # ---------------------------------------------------------

  for file in *(.N); do

    local ext=""
    local target=""

    # -------------------------------------------------------
    # Get extension
    # -------------------------------------------------------

    if [[ "$file" == *.* && "$file" != .* ]]; then
      ext="${file##*.}"
      ext="${ext:l}"
    fi

    # -------------------------------------------------------
    # Find matching category
    # -------------------------------------------------------

    if [[ -n "$ext" ]]; then
      target="${ext_to_dir[$ext]}"
    fi

    # -------------------------------------------------------
    # Unknown extension / no extension
    # -------------------------------------------------------

    if [[ -z "$target" ]]; then
      target="$unknown_target"
    fi

    # -------------------------------------------------------
    # Create destination
    # -------------------------------------------------------

    if ! mkdir -p -- "$target"; then
      print -P \
        "%F{red}Failed to create directory: $target%f"
      continue
    fi

    # -------------------------------------------------------
    # Dry run
    # -------------------------------------------------------

    if (( dry_run )); then

      if [[ "$target" == "$unknown_target" ]]; then
        print -P \
          "%F{yellow}[DRY] Would move unknown file: $file → $target/%f"
      else
        print -P \
          "%F{yellow}[DRY] Would move: $file → $target/%f"
      fi

      continue
    fi

    # -------------------------------------------------------
    # Confirmation
    # -------------------------------------------------------

    if (( confirm )); then

      print -P \
        "Move %B$file%b → %B$target/%b ? [y/N] "

      read -q "reply?" || {
        print
        print "Skipping"
        continue
      }

      print
    fi

    # -------------------------------------------------------
    # Move file
    # -------------------------------------------------------

    if mv -- "$file" "$target/"; then

      (( moved++ ))

      if [[ "$target" == "$unknown_target" ]]; then
        (( unknown_moved++ ))

        print -P \
          "%F{yellow}Unknown: $file → $target/%f"
      else
        print -P \
          "%F{green}Moved: $file → $target/%f"
      fi

    else

      print -P \
        "%F{red}Failed to move: $file%f"

    fi
  done

  # ---------------------------------------------------------
  # Find original folders
  # ---------------------------------------------------------

  local has_folders=0

  for folder in *(N/); do

    # Skip organizer-created folders
    [[ -n "${sorted_dirs[$folder]}" ]] && continue

    has_folders=1
    break
  done

  # ---------------------------------------------------------
  # Move original folders into folders/
  # ---------------------------------------------------------

  if (( has_folders )); then

    if (( dry_run )); then

      print -P \
        "%F{yellow}[DRY] Folder destination: $folders_target/%f"

    else

      if ! mkdir -p -- "$folders_target"; then
        print -P \
          "%F{red}Failed to create directory: $folders_target%f"
        return 1
      fi
    fi

    for folder in *(N/); do

      # Skip organizer-created directories
      [[ -n "${sorted_dirs[$folder]}" ]] && continue

      # Skip folders/ itself
      [[ "$folder" == "$folders_target" ]] && continue

      # -----------------------------------------------------
      # Dry run
      # -----------------------------------------------------

      if (( dry_run )); then

        print -P \
          "%F{yellow}[DRY] Would move folder: $folder → $folders_target/%f"

        continue
      fi

      # -----------------------------------------------------
      # Confirmation
      # -----------------------------------------------------

      if (( confirm )); then

        print -P \
          "Move folder %B$folder%b → %B$folders_target/%b ? [y/N] "

        read -q "reply?" || {
          print
          print "Skipping"
          continue
        }

        print
      fi

      # -----------------------------------------------------
      # Move folder
      # -----------------------------------------------------

      if mv -- "$folder" "$folders_target/"; then

        (( folders_moved++ ))

        print -P \
          "%F{green}Moved folder: $folder → $folders_target/%f"

      else

        print -P \
          "%F{red}Failed to move folder: $folder%f"

      fi
    done
  fi

  # ---------------------------------------------------------
  # Remove empty organizer directories
  # ---------------------------------------------------------

  for folder in *(N/); do

    # Never remove folders/
    [[ "$folder" == "$folders_target" ]] && continue

    # Only remove directories managed by organizer
    [[ -z "${sorted_dirs[$folder]}" ]] && continue

    if rmdir -- "$folder" 2>/dev/null; then

      print -P \
        "%F{blue}Removed empty dir: $folder%f"

    fi
  done

  # ---------------------------------------------------------
  # Summary
  # ---------------------------------------------------------

  print -P ""

  if (( dry_run )); then

    print -P \
      "%F{yellow}Dry run complete - no files or folders moved.%f"

  else

    print -P \
      "%F{green}Organized $moved file(s).%f"

    print -P \
      "%F{yellow}Unknown files: $unknown_moved%f"

    print -P \
      "%F{blue}Original folders moved: $folders_moved%f"

  fi

  cd - >/dev/null
}

# Zsh-compatible git analyzer function
git-analyzer() {
    local start_dir="${1:-$HOME/work}"
    
    echo "🔍 Scanning git repositories in: $start_dir"
    echo "================================================================================="
    
    local repos=(${(f)"$(find "$start_dir" -type d -name .git -exec dirname {} \; 2>/dev/null)"})
    local repo_count=${#repos}
    
    for repo_path in $repos; do
        local repo_name=${repo_path:t}
        echo "┌─ $repo_name ─────────────────────────────────────────────"
        echo "│ path: $repo_path"
        
        # Skip if not valid git repo
        [[ ! -d "$repo_path/.git" && ! -f "$repo_path/.git" ]] && {
            echo "│ Not a git repository"
            echo "└─────────────────────────────────────────────────────────"
            continue
        }
        
        pushd "$repo_path" >/dev/null
        
        # Current branch
        local current_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "ERROR")
        echo "│ Branch: $current_branch"
        
        # Status summary
        local status_count=$(git status --porcelain 2>/dev/null | wc -l)
        if [[ $status_count -eq 0 ]]; then
            echo "│ Status: 🟢 CLEAN"
        else
            echo "│ Status: 🔴 DIRTY ($status_count files)"
        fi
        
        # Stashes
        local stashes=$(git stash list 2>/dev/null)
        local stash_count=$(echo $stashes | wc -l)
        echo "│ Stashes: $stash_count"
        
        popd >/dev/null
        echo "└─────────────────────────────────────────────────────────"
        echo
    done
    
    echo "✅ Found $repo_count git repositories.[web:13]"
}

killport() { # kill port process
  kill -9 $(lsof -t -i :$1)
}

mac() {
  ssh -t asteroidstudio@192.168.1.77 "zsh -lic $(printf '%q' "$*")"
}
