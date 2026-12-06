#!/usr/bin/env bash
# Pick a docker/podman container or compose file and act on it. Uses the shared
# QML/fuzzel picker so the UI matches the rest of the shell.

set -eu

DIR="$(dirname "$0")"

# Prefer docker; fall back to podman.
if command -v docker >/dev/null && docker ps >/dev/null 2>&1; then
    ENG=docker
elif command -v podman >/dev/null && podman ps >/dev/null 2>&1; then
    ENG=podman
else
    notify-send "docker-picker" "No reachable docker/podman daemon" -a "Shell"; exit 1
fi

# Assemble label\tvalue lines.
lines=""
while IFS=$'\t' read -r id name state; do
    [[ -z "$id" ]] && continue
    icon="●"; [[ "$state" != running ]] && icon="○"
    lines+="$icon $name  [$state]  ($id)"$'\t'"container|$id"$'\n'
done < <($ENG ps -a --format '{{.ID}}\t{{.Names}}\t{{.State}}' 2>/dev/null || true)

cwd="$("$DIR/get-focused-cwd.sh" 2>/dev/null || true)"
if [[ -n "$cwd" ]]; then
    root="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || true)"
    [[ -z "$root" ]] && root="$cwd"
    while IFS= read -r f; do
        lines+="⚙ compose: ${f#$root/}"$'\t'"compose|$f"$'\n'
    done < <(find "$root" -maxdepth 3 -name 'docker-compose*.y*ml' -o -name 'compose.y*ml' 2>/dev/null | head -8)
fi

if [[ -z "$lines" ]]; then
    notify-send "docker-picker" "No containers or compose files found" -a "Shell"; exit 0
fi

pick="$(printf '%s' "$lines" | "$DIR/pick.sh" --prompt "$ENG: ")" || exit 0
[[ -z "$pick" ]] && exit 0

IFS='|' read -r kind payload <<<"$pick"

if [[ "$kind" == "container" ]]; then
    action="$(printf 'logs\nstop\nstart\nrestart\nshell (exec bash)\nremove' \
        | "$DIR/pick.sh" --prompt "action on $payload: ")" || exit 0
    case "$action" in
        logs)    exec kitty -1 --detach --title "$ENG logs $payload" "$ENG" logs -f "$payload" ;;
        stop)    "$ENG" stop "$payload"    && notify-send "$ENG" "stopped $payload"    -a Shell ;;
        start)   "$ENG" start "$payload"   && notify-send "$ENG" "started $payload"   -a Shell ;;
        restart) "$ENG" restart "$payload" && notify-send "$ENG" "restarted $payload" -a Shell ;;
        remove)  "$ENG" rm -f "$payload"   && notify-send "$ENG" "removed $payload"   -a Shell ;;
        "shell (exec bash)")
            exec kitty -1 --detach --title "$payload shell" "$ENG" exec -it "$payload" bash ;;
    esac
elif [[ "$kind" == "compose" ]]; then
    dir="$(dirname "$payload")"
    action="$(printf 'up -d\ndown\nrestart\nlogs -f\nps' \
        | "$DIR/pick.sh" --prompt "compose in $(basename "$dir"): ")" || exit 0
    case "$action" in
        "logs -f")
            exec kitty -1 --detach --title "compose logs" --directory "$dir" \
                "$ENG" compose -f "$payload" logs -f ;;
        *)
            exec kitty -1 --detach --title "compose $action" --directory "$dir" \
                bash -lc "$ENG compose -f '$payload' $action; echo; echo '── done. press any key ──'; read -n1" ;;
    esac
fi
