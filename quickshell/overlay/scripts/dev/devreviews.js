// Notification decisions for the dev-reviews tracker.
// Pure functions - runs under node (`require`) and QML (`import "devreviews.js" as ...`).
// No `.pragma`; export guarded for node.

function _today(nowISO) { return nowISO.slice(0, 10); }
function _hhmm(nowISO) {
    const d = new Date(nowISO);
    return `${String(d.getUTCHours()).padStart(2, "0")}:${String(d.getUTCMinutes()).padStart(2, "0")}`;
}

function computeNotifications(prevQueue, nextQueue, config, nowISO, state) {
    const prevKeys = new Set((prevQueue || []).map(p => p.key));
    const notified = new Set(state.notifiedKeys || []);
    const fired = [];
    const newKeys = new Set(notified);

    for (const pr of nextQueue || []) {
        if (pr.status === "needs-review" && !prevKeys.has(pr.key) && !notified.has(pr.key)) {
            fired.push({ key: pr.key, kind: "new", title: "New PR to review",
                         body: `${pr.repoShort}#${pr.number} - ${pr.title}`, url: pr.url });
            newKeys.add(pr.key);
        }
        const staleKey = "stale:" + pr.key;
        const staleable = pr.status === "needs-review" || pr.status === "reviewed-awaiting-merge";
        if (staleable && pr.ageDays > config.staleDays && !notified.has(staleKey)) {
            const awaiting = pr.status === "reviewed-awaiting-merge";
            fired.push({ key: pr.key, kind: awaiting ? "awaiting" : "stale",
                         title: awaiting ? "Reviewed, awaiting merge" : "Stale PR awaiting review",
                         body: `${pr.repoShort}#${pr.number} - ${pr.ageDays}d - ${pr.title}`, url: pr.url });
            newKeys.add(staleKey);
        }
    }

    let digestDate = state.lastDigestDate || "";
    const today = _today(nowISO);
    if (config.digestEnable && state.lastDigestDate !== today && _hhmm(nowISO) >= config.digestTime) {
        const c = { nr: 0, am: 0, cr: 0 };
        for (const pr of nextQueue || []) {
            if (pr.status === "needs-review") c.nr++;
            else if (pr.status === "reviewed-awaiting-merge") c.am++;
            else if (pr.status === "changes-requested") c.cr++;
        }
        fired.push({ key: "digest:" + today, kind: "digest", title: "PR review digest",
                     body: `${c.nr} to review · ${c.am} awaiting merge · ${c.cr} changes requested` });
        digestDate = today;
    }
    return { notifications: fired, newNotifiedKeys: Array.from(newKeys), digestDate };
}

if (typeof module !== "undefined") { module.exports = { computeNotifications }; }
