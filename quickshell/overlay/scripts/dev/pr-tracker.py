#!/usr/bin/env python3
"""Bridge gh + the Obsidian Work/Reviews vault into one JSON queue for archane.
Stdlib only. Set GH_BIN to override the gh binary (tests stub it)."""
import json, os, sys, subprocess, datetime, re

# Saved GitHub-search "views". Each PR is tagged with every scope it matches, so the UI
# can switch between "needs my review", "mine", "involved", etc. `gh search prs` only honors
# qualifiers as flags (a raw "review-requested:@me" query string is ignored), so each scope
# is a flag-arg list. @me resolves to the authenticated gh user. "involved" excludes my own
# PRs (no gh flag for that) by filtering on the resolved login.
# Override via config["scopes"]; honors config["reviewRequested"].
DEFAULT_SCOPES = [
    {"id": "review",   "args": ["--review-requested=@me", "--state=open"]},
    {"id": "mine",     "args": ["--author=@me", "--state=open"]},
    {"id": "assigned", "args": ["--assignee=@me", "--state=open"]},
    {"id": "involved", "args": ["--involves=@me", "--state=open"], "excludeAuthorMe": True},
]


def _labels(labels):
    # Keep GitHub's hex color (no leading #, "" when unset) so the UI can tint each chip.
    return [{"name": l["name"], "color": l.get("color") or ""} for l in (labels or [])]


def normalize_search(arr, scope):
    """Normalize `gh search prs` results, tagging each with its scope id."""
    out = []
    for x in arr:
        repo = x["repository"]["nameWithOwner"]
        short = x["repository"]["name"]
        out.append({
            "key": f'{short}#{x["number"]}', "repo": repo, "repoShort": short,
            "number": x["number"], "title": x["title"], "url": x["url"],
            "labels": _labels(x.get("labels")), "isDraft": x.get("isDraft", False),
            "author": (x.get("author") or {}).get("login", ""),
            "createdAt": x.get("createdAt", ""), "updatedAt": x.get("updatedAt", ""),
            "reviewDecision": "", "source": scope, "scopes": [scope],
        })
    return out


def normalize_watchlist(arr, repo):
    short = repo.split("/")[-1]
    out = []
    for x in arr:
        out.append({
            "key": f'{short}#{x["number"]}', "repo": repo, "repoShort": short,
            "number": x["number"], "title": x["title"], "url": x["url"],
            "labels": _labels(x.get("labels")), "isDraft": x.get("isDraft", False),
            "author": (x.get("author") or {}).get("login", ""),
            "createdAt": x.get("createdAt", ""), "updatedAt": x.get("updatedAt", ""),
            "reviewDecision": x.get("reviewDecision") or "", "source": "watchlist", "scopes": ["watching"],
        })
    return out


def merge_queue(a, b=None):
    """Dedupe by key, unioning each item's scope tags and back-filling author/reviewDecision."""
    by_key = {}
    for item in a + (b or []):
        k = item["key"]
        if k not in by_key:
            cur = dict(item)
            cur["scopes"] = list(item.get("scopes", []))
            by_key[k] = cur
        else:
            cur = by_key[k]
            for s in item.get("scopes", []):
                if s not in cur["scopes"]:
                    cur["scopes"].append(s)
            if not cur.get("reviewDecision") and item.get("reviewDecision"):
                cur["reviewDecision"] = item["reviewDecision"]
            if not cur.get("author") and item.get("author"):
                cur["author"] = item["author"]
    for cur in by_key.values():
        scopes = cur.get("scopes", [])
        cur["source"] = "both" if len(scopes) > 1 else (scopes[0] if scopes else cur.get("source", ""))
    return list(by_key.values())


def age_days(created_iso, now_dt):
    if not created_iso:
        return 0
    dt = datetime.datetime.fromisoformat(created_iso.replace("Z", "+00:00"))
    return (now_dt - dt).days


def derive_status(item, now_dt):
    if item.get("merged") or item.get("noteStatus") == "merged":
        return "merged-recently"
    if item.get("reviewDecision") == "CHANGES_REQUESTED":
        return "changes-requested"
    if item.get("reviewDecision") == "APPROVED" or item.get("noteStatus") == "reviewed":
        return "reviewed-awaiting-merge"
    if item.get("isDraft"):
        return "draft"
    return "needs-review"


def note_path(vault_dir, repo_short, number):
    return os.path.join(vault_dir, f"{repo_short}-pr-{number}.md")


def _frontmatter_bounds(lines):
    """Return (start, end) indices of the leading --- block, or None."""
    if not lines or lines[0].strip() != "---":
        return None
    for i in range(1, len(lines)):
        if lines[i].strip() == "---":
            return (0, i)
    return None


def read_note_status(path):
    try:
        lines = open(path, encoding="utf-8").read().splitlines()
    except OSError:
        return ""
    b = _frontmatter_bounds(lines)
    if not b:
        return ""
    for i in range(b[0] + 1, b[1]):
        m = re.match(r"\s*status:\s*(.*?)\s*$", lines[i])
        if m:
            return m.group(1).strip().strip('"').strip("'")
    return ""


def sync_note_frontmatter(path, status=None, merged=None):
    try:
        raw = open(path, encoding="utf-8").read()
    except OSError:
        return False
    lines = raw.splitlines(keepends=False)
    b = _frontmatter_bounds(lines)
    if not b:
        return False

    def set_key(key, value):
        if value is None:
            return
        bounds = _frontmatter_bounds(lines)
        pat = re.compile(rf"^(\s*{key}:).*$")
        for i in range(bounds[0] + 1, bounds[1]):
            if pat.match(lines[i]):
                lines[i] = f"{key}: {value}"
                return
        lines.insert(bounds[1], f"{key}: {value}")  # add before closing ---

    set_key("status", status)
    set_key("merged", merged)
    open(path, "w", encoding="utf-8").write("\n".join(lines) + ("\n" if raw.endswith("\n") else ""))
    return True


def gh_json(args):
    gh = os.environ.get("GH_BIN", "gh")
    try:
        out = subprocess.run([gh] + args, capture_output=True, text=True)
    except OSError:
        return []
    if out.returncode != 0 or not out.stdout.strip():
        return []
    try:
        return json.loads(out.stdout)
    except json.JSONDecodeError:
        return []


def gh_me():
    """The authenticated gh login (for excluding my own PRs from 'involved'). '' on failure."""
    gh = os.environ.get("GH_BIN", "gh")
    try:
        out = subprocess.run([gh, "api", "user", "--jq", ".login"], capture_output=True, text=True)
    except OSError:
        return ""
    return out.stdout.strip() if out.returncode == 0 else ""


def resolve_scopes(config):
    scopes = config.get("scopes")
    if scopes is None:
        # Fall back to defaults; honor the legacy reviewRequested toggle.
        scopes = [s for s in DEFAULT_SCOPES
                  if s["id"] != "review" or config.get("reviewRequested", True)]
    return [s for s in scopes if s.get("args") and s.get("enable", True)]


def build_queue(config, now_dt):
    items = []
    me = None  # resolved lazily, only if a scope needs it
    for sc in resolve_scopes(config):
        scoped = normalize_search(gh_json([
            "search", "prs", *sc["args"], "--limit", "40",
            "--json", "number,title,url,repository,labels,updatedAt,isDraft,createdAt,author"]), sc["id"])
        if sc.get("excludeAuthorMe"):
            if me is None:
                me = gh_me()
            if me:
                scoped = [it for it in scoped if (it["author"] or "").lower() != me.lower()]
        items += scoped
    for repo in config.get("repoWatchlist", []):
        items += normalize_watchlist(gh_json([
            "pr", "list", "--repo", repo, "--state", "open", "--limit", "40",
            "--json", "number,title,url,labels,updatedAt,isDraft,reviewDecision,author,createdAt"]), repo)
    queue = merge_queue(items)
    vault = config.get("vaultReviewsDir", "")
    for it in queue:
        p = note_path(vault, it["repoShort"], it["number"]) if vault else ""
        it["notePath"] = p
        it["hasNote"] = bool(p) and os.path.isfile(p)
        it["noteStatus"] = read_note_status(p) if it["hasNote"] else ""
        it["merged"] = False  # items from the open-PR queries are not merged
        it["ageDays"] = age_days(it.get("createdAt", ""), now_dt)
        it["status"] = derive_status(it, now_dt)
    # Sync merged/closed state into review notes that are no longer open and not terminal.
    open_keys = {it["key"] for it in queue}
    if vault and os.path.isdir(vault):
        for fn in os.listdir(vault):
            m = re.match(r"(.+)-pr-(\d+)\.md$", fn)
            if not m:
                continue
            short, num = m.group(1), int(m.group(2))
            key = f"{short}#{num}"
            path = os.path.join(vault, fn)
            st = read_note_status(path)
            if key in open_keys or st in ("merged", "closed", ""):
                continue
            repo = next((it["repo"] for it in queue if it["repoShort"] == short), None)
            view = gh_json(["pr", "view", str(num)] + (["--repo", repo] if repo else []) +
                           ["--json", "state,mergedAt"])
            if isinstance(view, dict) and view.get("state") in ("MERGED", "CLOSED"):
                sync_note_frontmatter(
                    path,
                    status="merged" if view["state"] == "MERGED" else "closed",
                    merged=(view.get("mergedAt") or "")[:10] or None)
    return queue


def main():
    cfg_path = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser(
        "~/.config/archane-config/dev-reviews.json")
    try:
        config = json.load(open(cfg_path))
    except OSError:
        config = {"reviewRequested": True, "repoWatchlist": [],
                  "vaultReviewsDir": os.path.expanduser("~/Documents/Work/Reviews")}
    now = datetime.datetime.now(datetime.timezone.utc)
    queue = build_queue(config, now)
    # Debug copy of the queue. Per-user: a shared /tmp path is owned by whichever
    # user wrote it first, and the crash that caused for everyone else showed
    # up as "GitHub unavailable". Best effort - stdout is what the shell reads.
    try:
        cache_dir = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or
                                 f"/tmp/quickshell-{os.getuid()}", "quickshell", "dev")
        os.makedirs(cache_dir, exist_ok=True)
        with open(os.path.join(cache_dir, "reviews.json"), "w") as fh:
            json.dump(queue, fh)
    except OSError:
        pass
    json.dump(queue, sys.stdout)


if __name__ == "__main__":
    main()
