#!/usr/bin/env bash
# Pick a snippet from ~/.local/state/quickshell/user/snippets.json and either
# type its body into the focused window (wtype) or copy it (wl-copy),
# depending on the snippet's optional "mode" field ("type" [default] or "clipboard").
#
# Placeholders: {{clip}} {{clip|<filter>}} {{date}} {{time}} {{monthday}} {{cursor}}.
# Filters are Python functions defined in snippet-transforms.py's FILTERS dict.
#
# The first picker entry is "+ New snippet..." - selecting it opens the
# Quickshell snippet editor dialog instead of typing anything.

set -eu

DIR="$(dirname "$0")"
SNIP="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/user/snippets.json"
TRANSFORMS="$DIR/snippet-transforms.py"
NEW_SENTINEL="__snippet_new__"
EDIT_SENTINEL="__snippet_edit__"

if [[ ! -r "$SNIP" ]]; then
    notify-send "snippet-expander" "No file at $SNIP - created a starter." -a "Shell"
    mkdir -p "$(dirname "$SNIP")"
    cat > "$SNIP" <<'EOF'
{
  "snippets": [
    { "name": "email",       "body": "cressilorenzo@gmail.com" },
    { "name": "console.log", "body": "console.log({{cursor}})" },
    { "name": "iso date",    "body": "{{date}}" },
    { "name": "typescript fn",
      "body": "export const {{cursor}} = (): void => {\n  \n}" },
    { "name": "clipboard as blockquote",
      "body": "> {{clip}}" }
  ]
}
EOF
fi

if ! command -v wtype >/dev/null; then
    notify-send "snippet-expander" "wtype not installed" -a "Shell"; exit 1
fi

mapfile -t names < <(python3 -c '
import json, sys
try:
    d = json.load(open(sys.argv[1]))
except Exception:
    d = {}
for s in d.get("snippets", []):
    print(s.get("name", ""))
' "$SNIP")

# Prepend the "add new" + "edit" entries (tab-separated label\tvalue so pick.sh maps to sentinel).
{
    printf '+ New snippet...\t%s\n' "$NEW_SENTINEL"
    if (( ${#names[@]} > 0 )); then
        printf '\xe2\x9c\x8f Edit snippet...\t%s\n' "$EDIT_SENTINEL"
    fi
    printf '%s\n' "${names[@]}"
} > /tmp/snippet-expander.items.$$
trap 'rm -f /tmp/snippet-expander.items.$$' EXIT

pick="$("$DIR/pick.sh" --prompt 'snippet: ' < /tmp/snippet-expander.items.$$)" || exit 0
[[ -z "$pick" ]] && exit 0

if [[ "$pick" == "$NEW_SENTINEL" ]]; then
    qs -c archane ipc call snippetEditor open >/dev/null 2>&1 || \
        notify-send "snippet-expander" "Could not open editor (is Quickshell running?)" -a "Shell"
    exit 0
fi

if [[ "$pick" == "$EDIT_SENTINEL" ]]; then
    target="$(printf '%s\n' "${names[@]}" | "$DIR/pick.sh" --prompt 'edit: ')" || exit 0
    [[ -z "$target" ]] && exit 0
    qs -c archane ipc call snippetEditor edit "$target" >/dev/null 2>&1 || \
        notify-send "snippet-expander" "Could not open editor (is Quickshell running?)" -a "Shell"
    exit 0
fi

clip="$(wl-paste --no-newline 2>/dev/null || true)"

# Resolve body + mode in Python: reads the record, applies filters, substitutes
# placeholders. Emits: "<mode>\n<base64 body>" - base64 keeps the body byte-exact
# through command substitution (which would otherwise strip trailing newlines).
resolved="$(SNIPPETS_FILE="$SNIP" SNIPPET_NAME="$pick" CLIP="$clip" \
    TRANSFORMS_PATH="$TRANSFORMS" \
    ISO_DATE="$(date +%F)" ISO_TIME="$(date +%T)" MONTHDAY="$(date +%B/%d)" \
    python3 <<'PY'
import base64, importlib.util, json, os, re, sys

with open(os.environ["SNIPPETS_FILE"]) as f:
    data = json.load(f)
name = os.environ["SNIPPET_NAME"]
record = next((s for s in data.get("snippets", []) if s.get("name") == name), None)
if record is None:
    sys.stdout.write("type\n")
    sys.exit(0)

body = record.get("body", "")
mode = record.get("mode", "type")
clip = os.environ["CLIP"]
transforms_path = os.environ["TRANSFORMS_PATH"]

_filters = None
def filters():
    global _filters
    if _filters is None:
        if os.path.exists(transforms_path):
            spec = importlib.util.spec_from_file_location("snippet_transforms", transforms_path)
            module = importlib.util.module_from_spec(spec)
            spec.loader.exec_module(module)
            _filters = getattr(module, "FILTERS", {}) or {}
        else:
            _filters = {}
    return _filters

def apply_filter(m):
    fname = m.group(1)
    fn = filters().get(fname)
    if not fn:
        print(f"snippet-expander: unknown filter '{fname}'", file=sys.stderr)
        return clip
    try:
        return fn(clip)
    except Exception as e:
        print(f"snippet-expander: filter '{fname}' failed: {e}", file=sys.stderr)
        return clip

body = re.sub(r"\{\{clip\|([\w-]+)\}\}", apply_filter, body)
body = body.replace("{{clip}}", clip)
body = body.replace("{{date}}", os.environ["ISO_DATE"])
body = body.replace("{{time}}", os.environ["ISO_TIME"])
body = body.replace("{{monthday}}", os.environ["MONTHDAY"])

sys.stdout.write(mode + "\n" + base64.b64encode(body.encode("utf-8")).decode())
PY
)"

mode="$(printf '%s\n' "$resolved" | head -n 1)"
body="$(printf '%s' "$resolved" | tail -n +2 | base64 -d)"

if [[ "$mode" == "clipboard" ]]; then
    if ! command -v wl-copy >/dev/null; then
        notify-send "snippet-expander" "wl-copy not installed" -a "Shell"; exit 1
    fi
    body="${body//\{\{cursor\}\}/}"
    printf '%s' "$body" | wl-copy
    notify-send "snippet-expander" "Copied '$pick' to clipboard" -a "Shell"
    exit 0
fi

# type mode - wait for picker to release focus so wtype targets the prior window
sleep 0.1

prefix="${body%%\{\{cursor\}\}*}"
if [[ "$prefix" == "$body" ]]; then
    wtype -- "$body"
else
    suffix="${body#*\{\{cursor\}\}}"
    wtype -- "$prefix"
    wtype -- "$suffix"
    n="${#suffix}"
    for ((i = 0; i < n; i++)); do wtype -k Left; done
fi
