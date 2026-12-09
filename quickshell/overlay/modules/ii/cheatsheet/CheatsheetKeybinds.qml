pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// archane: Keybinds tab of the floating cheatsheet (Super+/).
//
// Binds come live from Hyprland (HyprlandKeybinds.liveKeybinds, i.e.
// `hyprctl binds -j`), grouped by their "Category: Name" description.
// Section order, icons, column breaks and display-only "pseudo binds" come from
// ~/.config/hypr/cheat_categories.json, which the hl.cheat DSL writes.
Item {
    id: root

    property Item pager: null // card enter animations only
    property int staggerMs: 45

    // ── Section manifest (order / icon / column break / pseudo binds) ──────
    property var manifest: []
    FileView {
        path: `${Directories.config}/hypr/cheat_categories.json`
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { root.manifest = JSON.parse(text()).sections ?? []; }
            catch (e) { root.manifest = []; }
        }
    }

    // ── Display helpers ────────────────────────────────────────────────────
    readonly property var modNames: ({ "SUPER": "Super", "CTRL": "Ctrl", "CONTROL": "Ctrl", "ALT": "Alt", "SHIFT": "Shift", "CAPS": "Caps" })
    readonly property var keyNames: ({
        "Slash": "/", "Backslash": "\\", "Period": ".", "Comma": ",", "Semicolon": ";", "Apostrophe": "'",
        "Minus": "-", "Equal": "=", "Plus": "+", "Grave": "`", "BracketLeft": "[", "BracketRight": "]",
        "Return": "Enter", "RETURN": "Enter", "Escape": "Esc", "Backspace": "⌫", "BackSpace": "⌫", "Space": "Space",
        "Left": "←", "Right": "→", "Up": "↑", "Down": "↓", "Page_Up": "PgUp", "Page_Down": "PgDn",
        "Print": "PrtSc", "Tab": "Tab", "Delete": "Del", "Hash": "1…0", // "Hash" = any number key
        "mouse:272": "LMB", "mouse:273": "RMB", "mouse:274": "MMB", "mouse_up": "Scroll ↑", "mouse_down": "Scroll ↓",
        "XF86AudioRaiseVolume": "Vol +", "XF86AudioLowerVolume": "Vol −", "XF86AudioMute": "Mute",
        "XF86AudioMicMute": "Mic mute", "XF86AudioPlay": "▶/⏸", "XF86AudioPause": "⏸", "XF86AudioNext": "⏭",
        "XF86AudioPrev": "⏮", "XF86MonBrightnessUp": "Bright +", "XF86MonBrightnessDown": "Bright −",
    })
    function prettyMod(m) { return root.modNames[m.toUpperCase()] ?? m; }
    function prettyKey(k) {
        if (root.keyNames[k] !== undefined) return root.keyNames[k];
        return k.length === 1 ? k.toUpperCase() : k;
    }
    function parseMods(str) {
        return (str ?? "").split("+").map(s => s.trim()).filter(s => s.length > 0);
    }

    // ── Rows per category ──────────────────────────────────────────────────
    // A row is { mods: [..], keys: [..], name }. Binds that differ only by key
    // (workspace 1..10, directions) collapse into one row.
    readonly property var rowsByCategory: {
        const out = {};
        const index = {};
        for (const b of HyprlandKeybinds.liveKeybinds) {
            const cat = b.category || Translation.tr("Other");
            const mods = (b.mods ?? []).map(root.prettyMod);
            const id = `${cat}|${b.name}|${mods.join("+")}`;
            if (index[id]) {
                const k = root.prettyKey(b.key);
                if (!index[id].keys.includes(k)) index[id].keys.push(k);
                continue;
            }
            const row = { mods: mods, keys: [root.prettyKey(b.key)], name: b.name };
            index[id] = row;
            (out[cat] = out[cat] ?? []).push(row);
        }
        for (const s of root.manifest) {
            for (const p of (s.pseudo_binds ?? [])) {
                const row = { mods: root.parseMods(p.mods).map(root.prettyMod), keys: [root.prettyKey(p.key)], name: p.description, pseudo: true };
                const id = `${s.name}|${row.name}|${row.mods.join("+")}`;
                if (index[id]) continue;
                index[id] = row;
                (out[s.name] = out[s.name] ?? []).push(row);
            }
        }
        for (const cat of Object.keys(out)) out[cat] = root.sortRows(out[cat]);
        return out;
    }
    // ── Row order inside a section ─────────────────────────────────────────
    // Binds for the same feature stay together (screenshot / OCR / Lens,
    // record variants, workspace moves, pickers…). Feature groups are ordered
    // by their simplest chord; inside a group rows sort by modifiers (fewer
    // first, then Super < Alt < Ctrl < Shift) and then by where the key sits on
    // a QWERTY keyboard (row by row, left to right), so neighbouring keys stay
    // next to each other.
    readonly property var featureRules: [
        [/screenshot|\bocr\b|character recognition|\blens\b/i, "screenshot"],
        [/record/i, "record"],
        [/fullscreen|maximi[sz]e/i, "fullscreen"],
        [/^(float\/tile|pin|toggle pseudo)$/i, "tiling"],
        [/opacity|blur/i, "appearance"],
        [/wallpaper/i, "wallpaper"],
        [/notch|dashboard|quick settings|media tab|^toggle (tools|notes)$|ai chat/i, "notch"],
        [/keyboard/i, "keyboard"],
        [/picker|expander/i, "picker"],
        [/terminal/i, "terminal"],
        [/\block\b|suspend|power|sleep|reboot|logout|session/i, "power"],
        [/workspace|scratchpad/i, "workspace"],
        [/volume|mute|microphone|audio|track|play/i, "audio"],
        [/brightness|night light|zoom/i, "display"],
        [/config|keybinds|settings/i, "config"],
        [/\b(move|resize|focus|close|zap)\b/i, "window"],
    ]
    readonly property var leadingWords: /^(toggle|launch|open|select|copy|send|to|focus|enter|edit|restart|generate|switch|cycle|an?|the|random|active|last)\s+/i
    function featureOf(name) {
        for (const [re, feature] of root.featureRules)
            if (re.test(name)) return feature;
        let n = name.trim();
        while (root.leadingWords.test(n)) n = n.replace(root.leadingWords, "");
        return (n.split(/[\s(/]+/)[0] ?? n).toLowerCase();
    }
    readonly property var modOrder: ["Super", "Alt", "Ctrl", "Shift"]
    readonly property var keyboardOrder: [
        "esc", "f1", "f2", "f3", "f4", "f5", "f6", "f7", "f8", "f9", "f10", "f11", "f12", "prtsc",
        "`", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "+", "⌫",
        "tab", "q", "w", "e", "r", "t", "y", "u", "i", "o", "p", "[", "]", "\\",
        "caps", "a", "s", "d", "f", "g", "h", "j", "k", "l", ";", "'", "#", "enter",
        "z", "x", "c", "v", "b", "n", "m", ",", ".", "/",
        "space",
        "←", "↑", "→", "↓", "pgup", "pgdn", "del",
        "lmb", "rmb", "mmb", "scroll ↑", "scroll ↓",
    ]
    // Position of a (pretty) key label; "←/→", "H/J/K/L", "F4/⌫" use their first key.
    function keyPos(label) {
        const k = (label ?? "").toLowerCase();
        let i = root.keyboardOrder.indexOf(k);
        if (i < 0 && k.length > 1) i = root.keyboardOrder.indexOf(k.split(/[\/…]/)[0]);
        if (i < 0 && k.startsWith("scroll")) i = root.keyboardOrder.indexOf("scroll ↑");
        return i < 0 ? 900 : i; // media keys and anything unknown go last
    }
    function chordKey(row) {
        const mods = row.mods.map(m => { const i = root.modOrder.indexOf(m); return i < 0 ? 9 : i; }).sort().join("");
        return `${row.mods.length}|${mods}|${String(root.keyPos(row.keys[0])).padStart(3, "0")}`;
    }
    function sortRows(rows) {
        const groupKey = {};
        for (const r of rows) {
            const f = root.featureOf(r.name), k = root.chordKey(r);
            if (groupKey[f] === undefined || k < groupKey[f]) groupKey[f] = k;
        }
        return rows.slice().sort((a, b) => {
            const fa = root.featureOf(a.name), fb = root.featureOf(b.name);
            if (fa !== fb) return groupKey[fa] < groupKey[fb] ? -1 : groupKey[fa] > groupKey[fb] ? 1 : fa.localeCompare(fb);
            const ka = root.chordKey(a), kb = root.chordKey(b);
            return ka < kb ? -1 : ka > kb ? 1 : a.name.localeCompare(b.name);
        });
    }

    function keyLabel(keys) {
        if (keys.length <= 3) return keys.join("/");
        return `${keys[0]}…${keys[keys.length - 1]}`;
    }

    // ── Search ─────────────────────────────────────────────────────────────
    property string query: ""
    function matches(row, cat) {
        const terms = root.query.trim().toLowerCase().split(/\s+/).filter(t => t.length > 0);
        if (terms.length === 0) return true;
        const hay = `${cat} ${row.name} ${row.mods.join(" ")} ${row.keys.join(" ")}`.toLowerCase();
        return terms.every(t => hay.includes(t));
    }

    // Sections as columns: manifest order, split at column_break, then any
    // category Hyprland reports that the manifest doesn't know about.
    readonly property var columns: {
        const known = new Set();
        const cols = [[]];
        for (const s of root.manifest) {
            known.add(s.name);
            if (s.column_break && cols[cols.length - 1].length > 0) cols.push([]);
            cols[cols.length - 1].push({ name: s.name, icon: s.icon ?? "keyboard" });
        }
        const extra = Object.keys(root.rowsByCategory).filter(c => !known.has(c))
            .map(c => ({ name: c, icon: "keyboard" }));
        if (extra.length > 0) cols[cols.length - 1].push(...extra);
        // Drop sections with no (matching) rows, then empty columns.
        return cols.map(col => col
                .map(s => ({ name: s.name, icon: s.icon,
                             rows: (root.rowsByCategory[s.name] ?? []).filter(r => root.matches(r, s.name)) }))
                .filter(s => s.rows.length > 0))
            .filter(col => col.length > 0);
    }
    readonly property int matchCount: root.columns.reduce((n, col) => n + col.reduce((m, s) => m + s.rows.length, 0), 0)

    function focusSearch() { searchInput.forceActiveFocus(); }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // ── Search card ────────────────────────────────────────────────────
        DashboardCard {
            animScale: 1; animOpacity: 1; offsetX: 0; offsetY: 0
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            pager: root.pager
            staggerMs: root.staggerMs
            animIndex: 0
            travelY: -40

            RowLayout {
                anchors { fill: parent; leftMargin: 16; rightMargin: 10 }
                spacing: 10
                MaterialSymbol {
                    text: "search"
                    iconSize: Appearance.font.pixelSize.huge
                    color: Appearance.colors.colSubtext
                }
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    StyledTextInput {
                        id: searchInput
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        color: Appearance.colors.colOnLayer1
                        clip: true
                        onTextChanged: root.query = text
                        Keys.onEscapePressed: event => {
                            if (text.length > 0) { text = ""; event.accepted = true; }
                            else event.accepted = false; // let the notch close
                        }
                    }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: searchInput.text.length === 0
                        text: Translation.tr("Search keybinds by action, key or category")
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.small
                    }
                }
                StyledText {
                    text: root.query.length > 0
                        ? Translation.tr("%1 matches").arg(root.matchCount)
                        : Translation.tr("Ctrl+Tab switches tab · edit in hypr/custom/keybinds.lua")
                    color: Appearance.colors.colSubtext
                    font.pixelSize: Appearance.font.pixelSize.smaller
                }
            }
        }

        // ── Section columns ────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            Repeater {
                model: root.columns
                delegate: DashboardCard {
            animScale: 1; animOpacity: 1; offsetX: 0; offsetY: 0
                    id: column
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1 // equal widths
                    pager: root.pager
                    staggerMs: root.staggerMs
                    animIndex: index + 1
                    travelY: 60
                    clip: true

                    StyledFlickable {
                        anchors.fill: parent
                        anchors.margins: 12
                        contentWidth: width
                        contentHeight: sections.implicitHeight
                        clip: true

                        ColumnLayout {
                            id: sections
                            width: parent.width
                            spacing: 14

                            Repeater {
                                model: column.modelData
                                delegate: ColumnLayout {
                                    id: section
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.bottomMargin: 2
                                        spacing: 8
                                        MaterialShapeWrappedMaterialSymbol {
                                            shape: MaterialShape.Shape.Cookie6Sided
                                            text: section.modelData.icon
                                            iconSize: 16
                                            fill: 1
                                            padding: 5
                                            color: Appearance.colors.colSecondaryContainer
                                            colSymbol: Appearance.colors.colOnSecondaryContainer
                                        }
                                        StyledText {
                                            Layout.fillWidth: true
                                            text: section.modelData.name
                                            font.pixelSize: Appearance.font.pixelSize.normal
                                            font.weight: Font.DemiBold
                                            color: Appearance.colors.colOnLayer1
                                            elide: Text.ElideRight
                                        }
                                    }

                                    Repeater {
                                        model: section.modelData.rows
                                        delegate: Rectangle {
                                            id: bindRow
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: rowLayout.implicitHeight + 8
                                            radius: Appearance.rounding.small
                                            color: rowHover.hovered ? Appearance.colors.colLayer2Hover : "transparent"
                                            HoverHandler { id: rowHover }

                                            RowLayout {
                                                id: rowLayout
                                                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 6; rightMargin: 6 }
                                                spacing: 4
                                                Repeater {
                                                    model: bindRow.modelData.mods
                                                    delegate: KeyboardKey {
                                                        required property string modelData
                                                        key: modelData
                                                        pixelSize: Appearance.font.pixelSize.smallest ?? Appearance.font.pixelSize.smaller
                                                        keyColor: Appearance.colors.colLayer2
                                                        borderColor: Appearance.colors.colOutlineVariant
                                                    }
                                                }
                                                KeyboardKey {
                                                    key: root.keyLabel(bindRow.modelData.keys)
                                                    pixelSize: Appearance.font.pixelSize.smallest ?? Appearance.font.pixelSize.smaller
                                                    keyColor: Appearance.colors.colSecondaryContainer
                                                    borderColor: Appearance.colors.colSecondary
                                                }
                                                StyledText {
                                                    Layout.fillWidth: true
                                                    Layout.leftMargin: 6
                                                    text: bindRow.modelData.name
                                                    font.pixelSize: Appearance.font.pixelSize.small
                                                    color: bindRow.modelData.pseudo ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer1
                                                    elide: Text.ElideRight
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Nothing matched
            DashboardCard {
            animScale: 1; animOpacity: 1; offsetX: 0; offsetY: 0
                visible: root.columns.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                pager: root.pager
                staggerMs: root.staggerMs
                animIndex: 1
                travelY: 60
                StyledText {
                    anchors.centerIn: parent
                    text: HyprlandKeybinds.liveKeybinds.length === 0
                        ? Translation.tr("Loading keybinds…")
                        : Translation.tr("No keybinds match “%1”").arg(root.query)
                    color: Appearance.colors.colSubtext
                }
            }
        }
    }
}
