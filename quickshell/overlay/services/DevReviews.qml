pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.functions as CF
import Quickshell
import Quickshell.Io
import QtQuick
import "../scripts/dev/devreviews.js" as Logic

/**
 * Polls scripts/dev/pr-tracker.py for the PR-review queue, exposes it + counts,
 * and fires notify-send reminders (decided by devreviews.js). Display + remind only.
 */
Singleton {
    id: root
    readonly property var cfg: Config.options.dev.reviews
    property var queue: []
    property bool degraded: false
    property string lastUpdated: ""
    property var counts: ({ needsReview: 0, awaitingMerge: 0, changesRequested: 0, mergedRecently: 0 })

    function _recount() {
        let c = { needsReview: 0, awaitingMerge: 0, changesRequested: 0, mergedRecently: 0 };
        for (const it of root.queue) {
            if (it.status === "needs-review") c.needsReview++;
            else if (it.status === "reviewed-awaiting-merge") c.awaitingMerge++;
            else if (it.status === "changes-requested") c.changesRequested++;
            else if (it.status === "merged-recently") c.mergedRecently++;
        }
        root.counts = c;
    }

    function _writeConfigFile() {
        const data = {
            reviewRequested: root.cfg.reviewRequested,
            repoWatchlist: [...root.cfg.repoWatchlist],
            vaultReviewsDir: CF.FileUtils.trimFileProtocol(root.cfg.vaultReviewsDir),
            staleDays: root.cfg.staleDays,
            mergedWindowDays: root.cfg.mergedWindowDays,
        };
        configFile.setText(JSON.stringify(data));
    }

    function refresh() {
        if (!root.cfg.enable) return;
        root._writeConfigFile();
        trackerProc.running = true;
    }

    FileView { id: configFile; path: Directories.devReviewsConfig }

    Process {
        id: trackerProc
        property var prevQueue: []
        command: ["python3", CF.FileUtils.trimFileProtocol(`${Directories.scriptPath}/dev/pr-tracker.py`),
                  Directories.devReviewsConfig]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const next = JSON.parse(text);
                    root.degraded = false;
                    const nowISO = new Date().toISOString();
                    const state = {
                        notifiedKeys: [...(Persistent.states.devReviews.notifiedKeys ?? [])],
                        lastDigestDate: Persistent.states.devReviews.lastDigestDate ?? "",
                    };
                    const res = Logic.computeNotifications(trackerProc.prevQueue, next, {
                        staleDays: root.cfg.staleDays,
                        digestEnable: root.cfg.digestEnable,
                        digestTime: root.cfg.digestTime,
                    }, nowISO, state);
                    // PR notifications get a "View in repo" action; a waiting notify-send keeps the
                    // D-Bus sender alive so the action click can be received and opened (the shell's
                    // notification server only routes actions back to a live sender). The daily digest
                    // has no PR url, so it stays fire-and-forget.
                    res.notifications.forEach(n => {
                        if (n.url)
                            actionNotifComponent.createObject(root, { notif: n });
                        else
                            Quickshell.execDetached(["notify-send", n.title, n.body, "-a", "Shell"]);
                    });
                    // Prune notified keys to live PRs (+ digest markers) so the set can't grow forever.
                    const liveKeys = new Set();
                    next.forEach(it => { liveKeys.add(it.key); liveKeys.add("stale:" + it.key); });
                    Persistent.states.devReviews.notifiedKeys =
                        res.newNotifiedKeys.filter(k => liveKeys.has(k) || k.startsWith("digest:"));
                    if (res.digestDate) Persistent.states.devReviews.lastDigestDate = res.digestDate;
                    Persistent.states.devReviews.lastRefresh = nowISO;
                    root.queue = next;
                    trackerProc.prevQueue = next;
                    root._recount();
                    root.lastUpdated = nowISO;
                } catch (e) {
                    console.log("[DevReviews] parse failed:", e);
                    root.degraded = true;
                }
            }
        }
        onExited: (code) => { if (code !== 0) root.degraded = true; }
    }

    // A waiting notify-send per PR notification, created on demand. `-A view=...` shows the action
    // button and implies --wait, keeping the D-Bus sender alive so the shell's notification server can
    // route the click back; the chosen action's name is printed to stdout. We open the PR url on
    // "view", then self-destroy. (A dynamic object - not an Instantiator over a mutating model - so a
    // finished notification can't make its siblings re-fire.)
    Component {
        id: actionNotifComponent
        Process {
            id: notifProc
            property var notif
            running: true
            command: ["notify-send", "-a", "Shell", "-A", "view=View in repo",
                      notifProc.notif.title, notifProc.notif.body]
            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "view" && notifProc.notif.url)
                        Quickshell.execDetached(["xdg-open", notifProc.notif.url]);
                }
            }
            onExited: notifProc.destroy()
        }
    }

    Timer {
        interval: root.cfg.pollInterval
        repeat: true
        running: Config.ready && root.cfg.enable
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
