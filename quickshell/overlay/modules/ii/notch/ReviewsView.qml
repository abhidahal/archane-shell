import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

/**
 * PR-review queue (archane notch "PRs" tab; was the old cheatsheet Reviews tab), grouped by status,
 * with rich per-PR metadata and open-PR (browser) / open-note (obsidian://) actions.
 * Display + remind only - no mutations.
 */
Item {
    id: root
    implicitWidth: 760
    implicitHeight: 580

    readonly property int staleDays: Config.options.dev.reviews.staleDays

    // status -> presentation. Order here is also the section order.
    readonly property var statusOrder: ["needs-review", "changes-requested", "reviewed-awaiting-merge", "draft", "merged-recently"]
    readonly property var statusMeta: ({
        "needs-review":            { label: Translation.tr("Needs review"),      icon: "rate_review",   color: Appearance.colors.colPrimary },
        "changes-requested":       { label: Translation.tr("Changes requested"), icon: "edit",          color: Appearance.colors.colError },
        "reviewed-awaiting-merge": { label: Translation.tr("Awaiting merge"),    icon: "schedule",      color: Appearance.colors.colTertiary },
        "draft":                   { label: Translation.tr("Drafts"),            icon: "draft",         color: Appearance.colors.colSubtext },
        "merged-recently":         { label: Translation.tr("Recently merged"),   icon: "check_circle",  color: Appearance.colors.colSecondary },
    })

    // Scope = a saved GitHub-search "view". Each PR carries a `scopes` array (from the
    // tracker); the tab row lets you flip between them. "all" is the union.
    readonly property var scopeOrder: ["all", "review", "mine", "assigned", "involved", "watching"]
    readonly property var scopeMeta: ({
        "all":      { label: Translation.tr("All"),         icon: "inbox",          color: Appearance.colors.colOnLayer1 },
        "review":   { label: Translation.tr("Needs review"), icon: "rate_review",   color: Appearance.colors.colPrimary },
        "mine":     { label: Translation.tr("Mine"),        icon: "person",         color: Appearance.colors.colSecondary },
        "assigned": { label: Translation.tr("Assigned"),    icon: "assignment_ind", color: Appearance.colors.colTertiary },
        "involved": { label: Translation.tr("Involved"),    icon: "groups",         color: Appearance.colors.colTertiary },
        "watching": { label: Translation.tr("Watching"),    icon: "visibility",     color: Appearance.colors.colSubtext },
    })
    // Default to the actionable inbox; falls back to "all" if nothing needs review.
    property string scopeFilter: "review"

    function scopeCount(id) {
        if (id === "all") return DevReviews.queue.length;
        return DevReviews.queue.filter(it => (it.scopes ?? []).includes(id)).length;
    }
    // Scopes that actually have PRs right now (plus "all" and the current selection),
    // in preferred order - drives the tabs.
    readonly property var activeScopes: root.scopeOrder.filter(id =>
        id === "all" || id === root.scopeFilter || root.scopeCount(id) > 0)

    // If the active scope empties out after a refresh, fall back to "all".
    Connections {
        target: DevReviews
        function onQueueChanged() {
            if (root.scopeFilter !== "all" && root.scopeCount(root.scopeFilter) === 0)
                root.scopeFilter = "all";
        }
    }

    readonly property var scopedQueue: DevReviews.queue.filter(it =>
        root.scopeFilter === "all" || (it.scopes ?? []).includes(root.scopeFilter))

    // Queue sorted by section rank, then oldest-first within each section (most urgent on top).
    readonly property var sortedQueue: {
        const rank = {};
        root.statusOrder.forEach((s, i) => rank[s] = i);
        return root.scopedQueue.slice().sort((a, b) => {
            const ra = rank[a.status] ?? 99, rb = rank[b.status] ?? 99;
            if (ra !== rb) return ra - rb;
            return (b.ageDays ?? 0) - (a.ageDays ?? 0);
        });
    }
    // "status" (default) or "repo"
    property string groupMode: "status"
    // Bound to the search field; drives fuzzy filtering.
    readonly property string searchText: searchField.text

    // sortedQueue narrowed by the fuzzy search.
    readonly property var filteredQueue: root.sortedQueue.filter(it => root.searchMatch(it))

    // Unified [{ key, label, icon, color, count, items, repoFull }] for the section Repeater,
    // built from filteredQueue according to groupMode. Already in urgency order.
    readonly property var groups: {
        const q = root.filteredQueue;
        const rank = {};
        root.statusOrder.forEach((s, i) => rank[s] = i);
        const minRank = items => items.reduce((m, it) => Math.min(m, rank[it.status] ?? 99), 99);

        if (root.groupMode === "repo") {
            const order = [];
            const byRepo = {};
            for (const it of q) {
                const k = it.repoShort || it.repo || "?";
                if (!byRepo[k]) { byRepo[k] = []; order.push(k); }
                byRepo[k].push(it);
            }
            order.sort((a, b) => {
                const ua = minRank(byRepo[a]), ub = minRank(byRepo[b]);
                if (ua !== ub) return ua - ub;            // repo with the most urgent PR first
                return byRepo[b].length - byRepo[a].length; // then busiest repo
            });
            return order.map(k => {
                const items = byRepo[k];
                const topStatus = items.reduce((acc, it) =>
                    (rank[it.status] ?? 99) < (rank[acc.status] ?? 99) ? it : acc, items[0]).status;
                return { key: k, label: k, icon: "folder", color: root.statusColor(topStatus),
                         count: items.length, items: items, repoFull: items[0].repo };
            });
        }

        return root.statusOrder.map(s => {
            const items = q.filter(it => it.status === s);
            const meta = root.statusMeta[s] ?? {};
            return { key: s, label: meta.label ?? s, icon: meta.icon ?? "circle",
                     color: meta.color ?? Appearance.colors.colSubtext,
                     count: items.length, items: items, repoFull: "" };
        }).filter(g => g.count > 0);
    }

    function statusColor(s) { return (root.statusMeta[s] ?? {}).color ?? Appearance.colors.colSubtext; }

    // GitHub label hex ("9e645b", no #) → QML color, with luminance clamped into a mid band so
    // washed-out (very light) or near-black labels stay legible as chip text. Hue is preserved.
    function labelColor(hex) {
        if (!hex) return Appearance.colors.colOnSurfaceVariant;
        const h = hex.replace("#", "");
        if (!/^[0-9a-fA-F]{6}$/.test(h)) return Appearance.colors.colOnSurfaceVariant;
        let r = parseInt(h.slice(0, 2), 16), g = parseInt(h.slice(2, 4), 16), b = parseInt(h.slice(4, 6), 16);
        const lum = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
        if (lum > 0.72) { r *= 0.62; g *= 0.62; b *= 0.62; }            // darken washed-out labels
        else if (lum < 0.22) { r += (255 - r) * 0.45; g += (255 - g) * 0.45; b += (255 - b) * 0.45; } // lift near-black
        const to2 = v => Math.round(Math.max(0, Math.min(255, v))).toString(16).padStart(2, "0");
        return `#${to2(r)}${to2(g)}${to2(b)}`;
    }

    // Forgiving subsequence match: every char of `needle` appears in order within `haystack`.
    function fuzzySubseq(needle, haystack) {
        if (!needle) return true;
        let i = 0;
        for (let j = 0; j < haystack.length && i < needle.length; j++)
            if (haystack[j] === needle[i]) i++;
        return i === needle.length;
    }
    // A PR matches when every whitespace-separated token fuzzily matches its searchable text.
    function searchMatch(it) {
        const q = root.searchText.trim().toLowerCase();
        if (!q) return true;
        const meta = root.statusMeta[it.status] ?? {};
        const hay = (`${it.repoShort ?? ""} ${it.repo ?? ""} #${it.number} ${it.title ?? ""} `
            + `${it.author ?? ""} ${(it.labels ?? []).map(l => l.name).join(" ")} ${meta.label ?? it.status}`).toLowerCase();
        return q.split(/\s+/).every(tok => root.fuzzySubseq(tok, hay));
    }

    function openUrl(u) { if (u) Quickshell.execDetached(["xdg-open", u]); }
    function _dispatchTmux(query, fallback, name, cmd) {
        const script = FileUtils.trimFileProtocol(`${Directories.scriptPath}/dev/open-in-tmux.sh`);
        Quickshell.execDetached(["bash", script, Config.options.dev.reviews.tmuxSession ?? "Base",
            query ?? "", fallback ?? "", name ?? "", cmd ?? ""]);
    }
    // Jump to the repo (zoxide) in the configured kitty+tmux session.
    function openRepo(query, fallback) { root._dispatchTmux(query, fallback, "", ""); }
    // Same, but in a per-PR window that runs `gh pr checkout <number>`.
    function checkoutPr(query, fallback, number) {
        root._dispatchTmux(query, fallback, `${query}#${number}`, `gh pr checkout ${number}`);
    }
    function openNote(path) {
        if (!path) return;
        // Absolute filesystem path is the most robust obsidian:// form; vault disambiguates.
        const uri = `obsidian://open?vault=${encodeURIComponent(Config.options.dev.reviews.vaultName)}&path=${encodeURIComponent(path)}`;
        Quickshell.execDetached(["xdg-open", uri]);
    }
    function ageText(d) {
        if (!d || d <= 0) return Translation.tr("today");
        if (d === 1) return Translation.tr("1 day");
        return Translation.tr("%1 days").arg(d);
    }
    function relTime(iso) {
        if (!iso) return Translation.tr("never");
        const secs = Math.max(0, Math.floor((Date.now() - new Date(iso).getTime()) / 1000));
        if (secs < 60) return Translation.tr("just now");
        const m = Math.floor(secs / 60);
        if (m < 60) return Translation.tr("%1m ago").arg(m);
        const h = Math.floor(m / 60);
        if (h < 24) return Translation.tr("%1h ago").arg(h);
        return Translation.tr("%1d ago").arg(Math.floor(h / 24));
    }

    // ---- small reusable pieces -------------------------------------------------

    component Chip: Rectangle {
        id: chip
        property string text
        property string icon: ""
        property color accent: Appearance.colors.colSubtext
        property color textColor: accent
        implicitHeight: 20
        implicitWidth: chipRow.implicitWidth + 12
        radius: Appearance.rounding.full
        color: ColorUtils.transparentize(accent, 0.86)
        RowLayout {
            id: chipRow
            anchors.centerIn: parent
            spacing: 3
            MaterialSymbol {
                visible: chip.icon !== ""
                text: chip.icon
                iconSize: 13
                color: chip.textColor
                Layout.alignment: Qt.AlignVCenter
            }
            StyledText {
                text: chip.text
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: chip.textColor
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    component ActionButton: RippleButton {
        id: actionBtn
        property string iconName
        property string label
        implicitHeight: 32
        horizontalPadding: 11
        buttonRadius: Appearance.rounding.small
        colBackground: Appearance.colors.colLayer3
        colBackgroundHover: Appearance.colors.colLayer3Hover
        contentItem: RowLayout {
            spacing: 5
            MaterialSymbol {
                text: actionBtn.iconName
                iconSize: 17
                color: Appearance.colors.colOnLayer2
                Layout.alignment: Qt.AlignVCenter
            }
            StyledText {
                text: actionBtn.label
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colOnLayer2
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    // Segmented toggle button (group-by selector).
    component SegButton: RippleButton {
        id: seg
        property string label
        implicitHeight: 32
        horizontalPadding: 14
        buttonRadius: Appearance.rounding.full
        colBackground: Appearance.colors.colLayer2
        colBackgroundHover: Appearance.colors.colLayer2Hover
        colBackgroundToggled: Appearance.colors.colPrimary
        colBackgroundToggledHover: Appearance.colors.colPrimary
        contentItem: StyledText {
            text: seg.label
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: seg.toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colSubtext
        }
    }

    // Scope "view" tab: icon + label + count badge, accent-tinted when active.
    component ScopeTab: RippleButton {
        id: tab
        property string scopeId
        readonly property var meta: root.scopeMeta[tab.scopeId] ?? ({})
        readonly property int count: root.scopeCount(tab.scopeId)
        readonly property bool active: root.scopeFilter === tab.scopeId
        readonly property color accent: tab.meta.color ?? Appearance.colors.colSubtext
        implicitHeight: 34
        horizontalPadding: 12
        buttonRadius: Appearance.rounding.full
        colBackground: tab.active ? ColorUtils.transparentize(tab.accent, 0.8) : Appearance.colors.colLayer2
        colBackgroundHover: tab.active ? ColorUtils.transparentize(tab.accent, 0.72) : Appearance.colors.colLayer2Hover
        onClicked: root.scopeFilter = tab.scopeId
        contentItem: RowLayout {
            spacing: 6
            MaterialSymbol {
                text: tab.meta.icon ?? "circle"
                iconSize: 16
                color: tab.active ? tab.accent : Appearance.colors.colSubtext
                Layout.alignment: Qt.AlignVCenter
            }
            StyledText {
                text: tab.meta.label ?? tab.scopeId
                font.pixelSize: Appearance.font.pixelSize.small
                color: tab.active ? tab.accent : Appearance.colors.colOnLayer2
                Layout.alignment: Qt.AlignVCenter
            }
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: 17
                implicitWidth: Math.max(17, badgeText.implicitWidth + 8)
                radius: Appearance.rounding.full
                color: ColorUtils.transparentize(tab.active ? tab.accent : Appearance.colors.colSubtext, 0.78)
                StyledText {
                    id: badgeText
                    anchors.centerIn: parent
                    text: `${tab.count}`
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: tab.active ? tab.accent : Appearance.colors.colSubtext
                }
            }
        }
    }

    // ---- layout ----------------------------------------------------------------

    ColumnLayout {
        anchors { fill: parent; margins: 16 }
        spacing: 12

        // Header: title + last-updated + refresh
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            MaterialSymbol { text: "rate_review"; iconSize: 22; color: Appearance.colors.colOnLayer1 }
            StyledText {
                text: Translation.tr("PR Reviews")
                font.pixelSize: Appearance.font.pixelSize.large
                font.family: Appearance.font.family.title
                color: Appearance.colors.colOnLayer1
            }
            StyledText {
                Layout.fillWidth: true
                text: DevReviews.lastUpdated ? Translation.tr("updated %1").arg(root.relTime(DevReviews.lastUpdated)) : ""
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colSubtext
                verticalAlignment: Text.AlignVCenter
            }
            ActionButton {
                iconName: "refresh"
                label: Translation.tr("Refresh")
                onClicked: DevReviews.refresh()
            }
        }

        // Scope tabs: switch between saved GitHub-search "views".
        Flow {
            Layout.fillWidth: true
            spacing: 8
            visible: DevReviews.queue.length > 0
            Repeater {
                model: root.activeScopes
                delegate: ScopeTab {
                    required property string modelData
                    scopeId: modelData
                }
            }
        }

        // Search + group-by toggle
        RowLayout {
            Layout.fillWidth: true
            visible: DevReviews.queue.length > 0
            spacing: 10

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 38
                radius: Appearance.rounding.full
                color: Appearance.colors.colLayer2
                border.width: searchField.activeFocus ? 1 : 0
                border.color: Appearance.colors.colPrimary
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.IBeamCursor
                    onClicked: searchField.forceActiveFocus()
                }
                RowLayout {
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 8 }
                    spacing: 6
                    MaterialSymbol { text: "search"; iconSize: 18; color: Appearance.colors.colSubtext }
                    StyledTextInput {
                        id: searchField
                        Layout.fillWidth: true
                        color: Appearance.colors.colOnLayer2
                        font.pixelSize: Appearance.font.pixelSize.small
                        // placeholder
                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: searchField.text.length === 0
                            text: Translation.tr("Fuzzy search - repo, #number, title, author, label")
                            color: Appearance.colors.colSubtext
                            font: searchField.font
                            elide: Text.ElideRight
                        }
                    }
                    RippleButton {
                        visible: searchField.text.length > 0
                        implicitWidth: 24
                        implicitHeight: 24
                        buttonRadius: Appearance.rounding.full
                        colBackground: ColorUtils.transparentize(Appearance.colors.colLayer2, 1)
                        colBackgroundHover: Appearance.colors.colLayer2Hover
                        contentItem: MaterialSymbol { text: "close"; iconSize: 16; color: Appearance.colors.colSubtext; horizontalAlignment: Text.AlignHCenter }
                        onClicked: searchField.clear()
                    }
                }
            }

            SegButton {
                label: Translation.tr("By status")
                toggled: root.groupMode === "status"
                onClicked: root.groupMode = "status"
            }
            SegButton {
                label: Translation.tr("By repo")
                toggled: root.groupMode === "repo"
                onClicked: root.groupMode = "repo"
            }
        }

        // Degraded banner
        Rectangle {
            Layout.fillWidth: true
            visible: DevReviews.degraded
            implicitHeight: degradedRow.implicitHeight + 20
            radius: Appearance.rounding.small
            color: ColorUtils.transparentize(Appearance.colors.colError, 0.85)
            RowLayout {
                id: degradedRow
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 14 }
                spacing: 10
                MaterialSymbol { text: "error"; iconSize: 20; color: Appearance.colors.colError }
                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("GitHub unavailable. Run `gh auth login` in a terminal, then Refresh.")
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colOnLayer1
                    wrapMode: Text.WordWrap
                }
            }
        }

        // Grouped list
        StyledFlickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.filteredQueue.length > 0
            clip: true
            contentWidth: width
            contentHeight: groupsColumn.implicitHeight

            ColumnLayout {
                id: groupsColumn
                width: flick.width
                spacing: 14

                Repeater {
                    model: root.groups
                    delegate: ColumnLayout {
                        id: group
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 6

                        // Section header
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.bottomMargin: 2
                            spacing: 7
                            MaterialSymbol { text: group.modelData.icon; iconSize: 17; color: group.modelData.color }
                            StyledText {
                                text: group.modelData.label
                                font.pixelSize: Appearance.font.pixelSize.small
                                font.family: Appearance.font.family.title
                                color: group.modelData.color
                            }
                            StyledText {
                                text: `${group.modelData.count}`
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Appearance.colors.colSubtext
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                implicitHeight: 1
                                color: Appearance.colors.colOutlineVariant
                            }
                            // Open the whole repo in tmux when grouping by repo.
                            ActionButton {
                                visible: root.groupMode === "repo"
                                iconName: "terminal"
                                label: Translation.tr("Open")
                                implicitHeight: 26
                                onClicked: root.openRepo(group.modelData.label, group.modelData.repoFull)
                            }
                        }

                        // Rows for this group
                        Repeater {
                            model: group.modelData.items
                            delegate: Rectangle {
                                id: prRow
                                required property var modelData
                                readonly property bool stale: (prRow.modelData.ageDays ?? 0) >= root.staleDays
                                    && (prRow.modelData.status === "needs-review" || prRow.modelData.status === "changes-requested")
                                Layout.fillWidth: true
                                implicitHeight: rowContent.implicitHeight + 16
                                radius: Appearance.rounding.small
                                color: rowMouse.containsMouse ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer2

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton
                                    onClicked: root.openUrl(prRow.modelData.url)
                                }

                                RowLayout {
                                    id: rowContent
                                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 12 }
                                    spacing: 10

                                    // Status accent bar
                                    Rectangle {
                                        Layout.fillHeight: true
                                        Layout.topMargin: 4
                                        Layout.bottomMargin: 4
                                        implicitWidth: 3
                                        radius: 2
                                        color: root.statusColor(prRow.modelData.status)
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4

                                        // Title line
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8
                                            StyledText {
                                                text: root.groupMode === "repo"
                                                    ? `#${prRow.modelData.number}`
                                                    : `${prRow.modelData.repoShort}#${prRow.modelData.number}`
                                                color: Appearance.colors.colSubtext
                                                font.family: Appearance.font.family.monospace
                                                font.pixelSize: Appearance.font.pixelSize.smaller
                                            }
                                            StyledText {
                                                Layout.fillWidth: true
                                                text: prRow.modelData.title
                                                elide: Text.ElideRight
                                                color: Appearance.colors.colOnLayer2
                                                font.pixelSize: Appearance.font.pixelSize.small
                                            }
                                        }

                                        // Meta line: age, author, source, note, labels
                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Chip {
                                                icon: "schedule"
                                                text: root.ageText(prRow.modelData.ageDays)
                                                accent: prRow.stale ? Appearance.colors.colError : Appearance.colors.colSubtext
                                            }
                                            Chip {
                                                visible: !!prRow.modelData.author
                                                icon: "person"
                                                text: prRow.modelData.author ?? ""
                                                accent: Appearance.colors.colSubtext
                                            }
                                            Chip {
                                                visible: prRow.modelData.source === "watchlist" || prRow.modelData.source === "both"
                                                icon: "visibility"
                                                text: Translation.tr("watching")
                                                accent: Appearance.colors.colSubtext
                                            }
                                            Chip {
                                                visible: prRow.modelData.hasNote && !!prRow.modelData.noteStatus
                                                icon: "description"
                                                text: prRow.modelData.noteStatus ?? ""
                                                accent: Appearance.colors.colSecondary
                                            }
                                            Repeater {
                                                model: (prRow.modelData.labels ?? []).slice(0, 4)
                                                delegate: Chip {
                                                    required property var modelData
                                                    icon: "label"
                                                    text: modelData.name
                                                    accent: root.labelColor(modelData.color)
                                                }
                                            }
                                            Chip {
                                                visible: (prRow.modelData.labels ?? []).length > 4
                                                text: `+${(prRow.modelData.labels ?? []).length - 4}`
                                                accent: Appearance.colors.colOnSurfaceVariant
                                            }
                                        }
                                    }

                                    // Actions
                                    ActionButton {
                                        iconName: "terminal"
                                        label: Translation.tr("Term")
                                        Layout.alignment: Qt.AlignVCenter
                                        onClicked: root.openRepo(prRow.modelData.repoShort, prRow.modelData.repo)
                                    }
                                    ActionButton {
                                        iconName: "alt_route"
                                        label: Translation.tr("Checkout")
                                        Layout.alignment: Qt.AlignVCenter
                                        onClicked: root.checkoutPr(prRow.modelData.repoShort, prRow.modelData.repo, prRow.modelData.number)
                                    }
                                    ActionButton {
                                        iconName: "open_in_new"
                                        label: Translation.tr("PR")
                                        Layout.alignment: Qt.AlignVCenter
                                        onClicked: root.openUrl(prRow.modelData.url)
                                    }
                                    ActionButton {
                                        iconName: "description"
                                        label: Translation.tr("Note")
                                        enabled: prRow.modelData.hasNote
                                        Layout.alignment: Qt.AlignVCenter
                                        onClicked: root.openNote(prRow.modelData.notePath)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // No matches (search query or empty scope)
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: DevReviews.queue.length > 0 && root.filteredQueue.length === 0
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 8
                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: "search_off"
                    iconSize: 48
                    color: Appearance.colors.colSubtext
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.searchText.length > 0
                        ? Translation.tr("No PRs match “%1”").arg(root.searchText)
                        : Translation.tr("Nothing in %1 right now").arg((root.scopeMeta[root.scopeFilter] ?? {}).label ?? root.scopeFilter)
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer1
                }
            }
        }

        // Empty state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: DevReviews.queue.length === 0 && !DevReviews.degraded
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 8
                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: "inbox"
                    iconSize: 48
                    color: Appearance.colors.colSubtext
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Translation.tr("Inbox zero - no PRs need you 🎉")
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer1
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Translation.tr("Review requests and watched repos show up here.")
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                }
            }
        }

        // archane: GitHub unavailable and nothing loaded - keep the header at the top
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: DevReviews.degraded && DevReviews.queue.length === 0
        }
    }
}
