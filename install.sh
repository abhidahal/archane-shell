#!/usr/bin/env bash
# One-shot installer: end-4/dots-hyprland → end4-pC → archane layer.
#   git clone <this repo> ~/archane && ~/archane/install.sh
exec "$(dirname "$(readlink -f "$0")")/bin/archane" install "$@"
