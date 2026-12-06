"""Named text transforms for snippet-expander.sh's {{clip|<filter>}} placeholder.

Add a new filter by defining a function `(clip: str) -> str` and registering
it in the FILTERS dict at the bottom.
"""
import re
import sys


def release_notes(clip: str) -> str:
    """Deploy-tool log -> UAT release-notes block.

    Grabs every `[<repo>] Deploy PR #<num>` line and takes the release name
    from the last `Done (branch: X -> Y)` line's target.
    """
    deploys = re.findall(r"^\[(\w+)\] Deploy PR #(\d+)", clip, re.M)
    targets = re.findall(r"Done \(branch: \S+ -> ([^\s)]+)\)", clip)
    if not deploys:
        print(
            "snippet-transforms: no 'Deploy PR' lines found in clipboard",
            file=sys.stderr,
        )
        return clip
    name = targets[-1] if targets else "<unknown>"
    lines = [f"* {repo}: #{num}" for repo, num in deploys]
    return "New to be release UAT:\nName: " + name + "\n" + "\n".join(lines)


def uat_deploys(clip: str) -> str:
    """Turn the Docker Compose Generator's container list into UAT links."""
    containers = clip.split("Docker containers and individual controls", 1)
    if len(containers) != 2:
        print("snippet-transforms: no container list found in clipboard", file=sys.stderr)
        return clip
    table = containers[1].split("Recent operations", 1)[0]
    row = re.compile(
        r"^(?:[0-9a-f]{12}_)?([a-z0-9]+(?:-[a-z0-9]+)*)-"
        r"(?:accounting_inventory|accounting|app|ebcelery|ebdb|ebrabbitmq_ori|ebredis|next)"
        r"-1(?:registry\.theasteroid\.tech/|bitnamilegacy/|rabbitmq:|asteroidsamrat/)",
        re.M,
    )
    names = list(dict.fromkeys(row.findall(table)))
    if not names:
        print("snippet-transforms: no deployments found in container list", file=sys.stderr)
        return clip

    entries = [
        f"{number}. {name.replace('-', ' ').title()}\n"
        f"https://ui-{name}.evie.theasteroid.tech/#/sign-in"
        for number, name in enumerate(names, 1)
    ]
    return "Currently in UAT — Status Update\n\n" + "\n\n".join(entries)


FILTERS = {
    "release-notes": release_notes,
    "uat-deploys": uat_deploys,
}
