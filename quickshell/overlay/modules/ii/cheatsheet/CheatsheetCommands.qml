pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// archane: Commands tab of the floating cheatsheet (Super+/).
//
// A palette over the shell's aliases, functions, builtins and binaries. Enter or
// click copies; pin favourites (saved in illogical-impulse/cheatsheet-pins.json);
// Tab cycles the type filter; Space/i shows tldr / alias expansion / function body.
Item {
    id: root

    property Item pager: null // card enter animations only
    property int staggerMs: 45

    // ---- command list ----------------------------------------------------------
    // Each command is { name, type } where type is alias|function|builtin|binary.
    property var allCommands: []
    property string filterText: ""
    readonly property int allCommandsCount: allCommands.length
    readonly property var filteredCommands: {
        const q = root.filterText.trim().toLowerCase();
        if (q.length === 0) return root.allCommands;
        return root.allCommands.filter(c => c.name.toLowerCase().includes(q) || c.type.includes(q));
    }
    function refreshCommands() { commandsProc.running = false; commandsProc.running = true; }

    Process {
        id: commandsProc
        // "type\tname" per line, deduped by name keeping the most specific type
        // (alias > function > builtin > binary), sorted by name.
        command: ["bash", "-lc", `
            {
              zsh -ic 'print -rl -- \${(k)aliases}'   2>/dev/null | sed 's/^/alias\t/'
              zsh -ic 'print -rl -- \${(k)functions}' 2>/dev/null | sed 's/^/function\t/'
              zsh -ic 'print -rl -- \${(k)builtins}'  2>/dev/null | sed 's/^/builtin\t/'
              zsh -ic 'print -rl -- \${(k)commands}'  2>/dev/null | sed 's/^/binary\t/'
              compgen -c 2>/dev/null | sed 's/^/binary\t/'
            } | awk -F'\t' 'NF==2 && $2 != "" && $2 !~ /^_/ && !seen[$2]++' | sort -t'\t' -k2,2
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                root.allCommands = text.split(/\r?\n/)
                    .map(line => {
                        const i = line.indexOf("\t");
                        return i < 0 ? { name: line.trim(), type: "binary" }
                                     : { type: line.slice(0, i).trim(), name: line.slice(i + 1).trim() };
                    })
                    // Drop names with no letters (`[`, `.`, `2`) - noise, except your aliases.
                    .filter(c => c.name.length > 0 && (c.type === "alias" || /[A-Za-z]/.test(c.name)));
            }
        }
    }

    // ---- pins (saved to a small JSON file) ---------------------------------------
    property var pinnedList: []
    FileView {
        id: pinsFile
        path: `${Directories.shellConfig}/cheatsheet-pins.json`
        onLoaded: {
            try { root.pinnedList = JSON.parse(text()); } catch (e) { root.pinnedList = []; }
        }
    }
    function isPinned(name) { return root.pinnedList.includes(name); }
    function togglePin(name) {
        if (!name) return;
        const arr = [...root.pinnedList];
        const i = arr.indexOf(name);
        if (i >= 0) arr.splice(i, 1); else arr.push(name);
        root.pinnedList = arr;
        pinsFile.setText(JSON.stringify(arr));
    }

    // ---- grid sizing -------------------------------------------------------------
    property real cardSpacing: 8
    readonly property int cardColumns: Math.max(2, Math.floor(commandsGrid.width / 240))
    // cellWidth must tile the grid exactly (cell = card + spacing), or rows under-fill.
    readonly property real cellWidth: Math.floor((commandsGrid.width - 1) / cardColumns)
    readonly property real cardWidth: Math.max(80, root.cellWidth - root.cardSpacing)

    // ---- type taxonomy ---------------------------------------------------------
    readonly property var typeOrder: ["all", "pinned", "alias", "function", "builtin", "binary"]
    readonly property var typeMeta: ({
        "all":      { label: Translation.tr("All"),       icon: "apps",     color: Appearance.colors.colOnLayer1 },
        "pinned":   { label: Translation.tr("Pinned"),    icon: "push_pin", color: Appearance.colors.colPrimary },
        "alias":    { label: Translation.tr("Aliases"),   icon: "shortcut", color: Appearance.colors.colPrimary },
        "function": { label: Translation.tr("Functions"), icon: "code",     color: Appearance.colors.colSecondary },
        "builtin":  { label: Translation.tr("Builtins"),  icon: "build",    color: Appearance.colors.colTertiary },
        "binary":   { label: Translation.tr("Binaries"),  icon: "terminal", color: Appearance.colors.colSubtext },
    })
    property string typeFilter: "all"

    function typeColor(t) { return (root.typeMeta[t] ?? {}).color ?? Appearance.colors.colSubtext; }
    function typeCount(t) {
        if (t === "all") return root.filteredCommands.length;
        if (t === "pinned") return root.filteredCommands.filter(c => root.isPinned(c.name)).length;
        return root.filteredCommands.filter(c => c.type === t).length;
    }
    readonly property var activeTypes: root.typeOrder.filter(t =>
        t === "all" || t === root.typeFilter || root.typeCount(t) > 0)

    // Commands shown in the grid (text filter ∩ type filter), pinned hoisted to the top.
    readonly property var displayCommands: {
        const base = root.typeFilter === "pinned" ? root.filteredCommands.filter(c => root.isPinned(c.name))
            : root.typeFilter === "all" ? root.filteredCommands
            : root.filteredCommands.filter(c => c.type === root.typeFilter);
        // Pinned first, then exact/prefix matches while searching, then your own
        // aliases and functions before builtins and binaries; name breaks ties.
        const q = root.filterText.trim().toLowerCase();
        const rank = { "alias": 0, "function": 1, "builtin": 2, "binary": 3 };
        const score = c => (root.isPinned(c.name) ? 0 : 1000)
            + (q.length === 0 ? 0 : c.name.toLowerCase() === q ? 0 : c.name.toLowerCase().startsWith(q) ? 100 : 200)
            + (rank[c.type] ?? 4) * 10;
        return [...base].sort((a, b) => score(a) - score(b) || a.name.localeCompare(b.name));
    }

    // ---- copy + feedback -------------------------------------------------------
    property string copiedName: ""
    Timer { id: copiedTimer; interval: 1100; onTriggered: root.copiedName = "" }
    function copy(name) {
        if (!name) return;
        Quickshell.clipboardText = String(name);
        root.copiedName = name;
        copiedTimer.restart();
    }

    // ---- info panel (tldr / alias / function) ----------------------------------
    property bool infoVisible: false
    property bool infoLoading: false
    property string infoName: ""
    property string infoType: ""
    property string infoText: ""
    property var infoCache: ({})
    readonly property string _infoScript: `
        n="$1"; t="$2"
        case "$t" in
          alias)
            exp="$(zsh -ic 'alias -- "$1"' zsh "$n" 2>/dev/null | sed 's/^[^=]*=//')"
            [ -n "$exp" ] && printf 'Alias expands to:\n  %s\n\n' "$exp" ;;
          function)
            body="$(zsh -ic 'whence -f -- "$1"' zsh "$n" 2>/dev/null | head -60)"
            [ -n "$body" ] && printf '%s\n\n' "$body" ;;
        esac
        command -v tldr >/dev/null 2>&1 && NO_COLOR=1 timeout 8 tldr "$n" 2>/dev/null
        exit 0
    `

    function showInfo(name, type) {
        if (!name) return;
        root.infoName = name;
        root.infoType = type;
        root.infoVisible = true;
        if (root.infoCache[name] !== undefined) {
            root.infoText = root.infoCache[name];
            root.infoLoading = false;
            return;
        }
        root.infoText = "";
        root.infoLoading = true;
        infoProc.running = false;
        infoProc.running = true;
    }
    function hideInfo() { root.infoVisible = false; }

    Process {
        id: infoProc
        command: ["bash", "-lc", root._infoScript, "bash", root.infoName, root.infoType]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.replace(/\s+$/, "");
                root.infoText = t;
                root.infoCache[root.infoName] = t;
                root.infoLoading = false;
            }
        }
    }


    // ---- type tab --------------------------------------------------------------
    component TypeTab: RippleButton {
        id: tab
        property string typeId
        readonly property var meta: root.typeMeta[tab.typeId] ?? ({})
        readonly property int count: root.typeCount(tab.typeId)
        readonly property bool active: root.typeFilter === tab.typeId
        readonly property color accent: tab.meta.color ?? Appearance.colors.colSubtext
        implicitHeight: 32
        horizontalPadding: 12
        buttonRadius: Appearance.rounding.full
        colBackground: tab.active ? ColorUtils.transparentize(tab.accent, 0.8) : Appearance.colors.colLayer2
        colBackgroundHover: tab.active ? ColorUtils.transparentize(tab.accent, 0.72) : Appearance.colors.colLayer2Hover
        onClicked: root.typeFilter = tab.typeId
        contentItem: RowLayout {
            spacing: 6
            MaterialSymbol {
                text: tab.meta.icon ?? "circle"
                iconSize: 16
                color: tab.active ? tab.accent : Appearance.colors.colSubtext
                Layout.alignment: Qt.AlignVCenter
            }
            StyledText {
                text: tab.meta.label ?? tab.typeId
                font.pixelSize: Appearance.font.pixelSize.small
                color: tab.active ? tab.accent : Appearance.colors.colOnLayer2
                Layout.alignment: Qt.AlignVCenter
            }
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: 17
                implicitWidth: Math.max(17, badge.implicitWidth + 8)
                radius: Appearance.rounding.full
                color: ColorUtils.transparentize(tab.active ? tab.accent : Appearance.colors.colSubtext, 0.78)
                StyledText {
                    id: badge
                    anchors.centerIn: parent
                    text: `${tab.count}`
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: tab.active ? tab.accent : Appearance.colors.colSubtext
                }
            }
        }
    }

    // Small icon button used inside cards (pin / info).
    component CardIconButton: RippleButton {
        id: cib
        property string iconName
        property color iconColor: Appearance.colors.colSubtext
        implicitWidth: 26
        implicitHeight: 26
        buttonRadius: Appearance.rounding.full
        contentItem: MaterialSymbol {
            anchors.centerIn: parent
            text: cib.iconName
            iconSize: Appearance.font.pixelSize.normal
            color: cib.iconColor
            horizontalAlignment: Text.AlignHCenter
        }
    }

    // Loaded once at shell start (the refresh button reloads).
    Component.onCompleted: root.refreshCommands()
    function focusSearch() { commandFilterField.forceActiveFocus(); }

    // ---- layout ----------------------------------------------------------------
    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // Search + type filters
        DashboardCard {
            animScale: 1; animOpacity: 1; offsetX: 0; offsetY: 0
            Layout.fillWidth: true
            Layout.preferredHeight: headerColumn.implicitHeight + 20
            pager: root.pager
            staggerMs: root.staggerMs
            animIndex: 0
            travelY: -40

            ColumnLayout {
                id: headerColumn
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 16; rightMargin: 10 }
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    MaterialSymbol {
                        text: "search"
                        iconSize: Appearance.font.pixelSize.huge
                        color: Appearance.colors.colSubtext
                    }

                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 32

                        StyledTextInput {
                            id: commandFilterField
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            color: Appearance.colors.colOnLayer1
                            clip: true
                            onTextChanged: root.filterText = text

                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    if (root.displayCommands.length > 0) {
                                        root.copy(root.displayCommands[Math.max(0, commandsGrid.currentIndex)].name);
                                        event.accepted = true;
                                    }
                                } else if (event.key === Qt.Key_Down) {
                                    if (root.displayCommands.length > 0) {
                                        if (commandsGrid.currentIndex < 0) commandsGrid.currentIndex = 0;
                                        commandsGrid.forceActiveFocus();
                                        event.accepted = true;
                                    }
                                } else if (event.key === Qt.Key_Tab) {
                                    const i = root.activeTypes.indexOf(root.typeFilter);
                                    root.typeFilter = root.activeTypes[(i + 1) % root.activeTypes.length];
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Escape && text.length > 0) {
                                    text = "";
                                    event.accepted = true;
                                }
                            }
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: commandFilterField.text.length === 0
                            text: Translation.tr("Search commands · Enter copies · ↓ browse · Space info · Tab type")
                            color: Appearance.colors.colSubtext
                            font.pixelSize: Appearance.font.pixelSize.small
                        }
                    }

                    StyledText {
                        color: root.copiedName.length > 0 ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        text: root.copiedName.length > 0
                            ? Translation.tr("Copied “%1”").arg(root.copiedName)
                            : Translation.tr("%1 of %2").arg(root.displayCommands.length).arg(root.allCommandsCount)
                    }

                    CardIconButton {
                        iconName: "refresh"
                        onClicked: root.refreshCommands()
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: root.allCommandsCount > 0
                    Repeater {
                        model: root.activeTypes
                        delegate: TypeTab {
                            required property string modelData
                            typeId: modelData
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // Command grid
            DashboardCard {
            animScale: 1; animOpacity: 1; offsetX: 0; offsetY: 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                pager: root.pager
                staggerMs: root.staggerMs
                animIndex: 1
                travelY: 60
                clip: true

                        GridView {
                    id: commandsGrid
                    anchors.fill: parent
                    anchors.margins: 10
                    clip: true
                    model: root.displayCommands
                    currentIndex: -1
                    keyNavigationEnabled: true
                    keyNavigationWraps: false
                    boundsBehavior: Flickable.StopAtBounds
                    cellWidth: root.cellWidth
                    cellHeight: 46
                    ScrollBar.horizontal: ScrollBar { policy: ScrollBar.AlwaysOff }
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
    
                    onModelChanged: currentIndex = -1
    
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (commandsGrid.currentIndex >= 0)
                                root.copy(root.displayCommands[commandsGrid.currentIndex].name);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Space || event.key === Qt.Key_I) {
                            if (commandsGrid.currentIndex >= 0) {
                                const c = root.displayCommands[commandsGrid.currentIndex];
                                root.showInfo(c.name, c.type);
                            }
                            event.accepted = true;
                        } else if (event.key === Qt.Key_P) {
                            if (commandsGrid.currentIndex >= 0)
                                root.togglePin(root.displayCommands[commandsGrid.currentIndex].name);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Escape) {
                            if (root.infoVisible) root.hideInfo();
                            else commandFilterField.forceActiveFocus();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up && commandsGrid.currentIndex < root.cardColumns) {
                            commandFilterField.forceActiveFocus();
                            event.accepted = true;
                        }
                    }
    
                    delegate: Rectangle {
                        id: card
                        required property var modelData
                        required property int index
                        readonly property bool copied: card.modelData.name === root.copiedName
                        readonly property bool pinned: root.pinnedList.includes(card.modelData.name)
                        readonly property color accent: root.typeColor(card.modelData.type)
                        readonly property bool current: GridView.isCurrentItem
                        // HoverHandler (not MouseArea.containsMouse) so moving onto a child action
                        // button doesn't drop the card's hover and make the icons flicker.
                        readonly property bool hovered: cardHover.hovered
                        readonly property bool showActions: card.hovered || card.current
                        width: root.cardWidth
                        height: 40
                        radius: Appearance.rounding.verysmall
                        color: card.copied ? ColorUtils.transparentize(Appearance.colors.colPrimary, 0.82)
                            : (card.hovered ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer2)
                        border.width: 1
                        border.color: card.copied ? Appearance.colors.colPrimary
                            : (card.current ? Appearance.colors.colPrimary
                                : (card.hovered ? Appearance.colors.colPrimary : Appearance.colors.colOutlineVariant))
    
                        HoverHandler { id: cardHover; cursorShape: Qt.PointingHandCursor }
    
                        MouseArea {
                            id: rowArea
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton
                            onClicked: {
                                commandsGrid.currentIndex = card.index;
                                root.copy(card.modelData.name);
                            }
                        }
    
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 4
                            spacing: 6
    
                            Rectangle {
                                implicitWidth: 8
                                implicitHeight: 8
                                radius: Appearance.rounding.full
                                color: card.accent
                                Layout.alignment: Qt.AlignVCenter
                            }
    
                            StyledText {
                                Layout.fillWidth: true
                                text: card.modelData.name
                                elide: Text.ElideRight
                                font.family: Appearance.font.family.monospace
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colOnLayer2
                            }
    
                            CardIconButton {
                                visible: card.pinned || card.showActions
                                iconName: "push_pin"
                                iconColor: card.pinned ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                                onClicked: root.togglePin(card.modelData.name)
                            }
    
                            CardIconButton {
                                visible: card.showActions
                                iconName: "info"
                                onClicked: {
                                    commandsGrid.currentIndex = card.index;
                                    root.showInfo(card.modelData.name, card.modelData.type);
                                }
                            }
    
                            MaterialSymbol {
                                visible: card.copied || card.showActions
                                text: card.copied ? "check" : "content_copy"
                                iconSize: Appearance.font.pixelSize.normal
                                color: card.copied ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                                Layout.rightMargin: 6
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }
                    }
                }
    
                StyledText {
                    anchors.centerIn: parent
                    visible: root.displayCommands.length === 0
                    color: Appearance.colors.colSubtext
                    text: root.allCommandsCount === 0
                        ? Translation.tr("No commands loaded yet")
                        : (root.typeFilter === "pinned"
                            ? Translation.tr("No pinned commands yet - tap the pin on a card")
                            : Translation.tr("No commands match your filter"))
                }
            }

            // Info panel (tldr / alias / function)
            DashboardCard {
            animScale: 1; animOpacity: 1; offsetX: 0; offsetY: 0
                visible: root.infoVisible
                Layout.fillHeight: true
                Layout.preferredWidth: 420
                pager: root.pager
                staggerMs: root.staggerMs
                animIndex: 2
                travelX: 200
                clip: true

                        ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 6
    
                    // Header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Rectangle {
                            implicitWidth: 8; implicitHeight: 8
                            radius: Appearance.rounding.full
                            color: root.typeColor(root.infoType)
                            Layout.alignment: Qt.AlignVCenter
                        }
                        StyledText {
                            text: root.infoName
                            font.family: Appearance.font.family.monospace
                            font.pixelSize: Appearance.font.pixelSize.normal
                            color: Appearance.colors.colOnLayer1
                        }
                        StyledText {
                            text: (root.typeMeta[root.infoType] ?? {}).label ?? root.infoType
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colSubtext
                        }
                        Item { Layout.fillWidth: true }
                        CardIconButton {
                            iconName: "push_pin"
                            iconColor: root.isPinned(root.infoName) ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                            onClicked: root.togglePin(root.infoName)
                        }
                        CardIconButton {
                            iconName: "content_copy"
                            onClicked: root.copy(root.infoName)
                        }
                        CardIconButton {
                            iconName: "close"
                            onClicked: root.hideInfo()
                        }
                    }
    
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Appearance.colors.colOutlineVariant
                    }
    
                    // Body
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
    
                        StyledText {
                            anchors.centerIn: parent
                            visible: root.infoLoading
                            text: Translation.tr("Loading…")
                            color: Appearance.colors.colSubtext
                            font.pixelSize: Appearance.font.pixelSize.small
                        }
    
                        StyledText {
                            anchors.centerIn: parent
                            visible: !root.infoLoading && root.infoText.length === 0
                            text: Translation.tr("No info available (try `tldr --update`)")
                            color: Appearance.colors.colSubtext
                            font.pixelSize: Appearance.font.pixelSize.small
                        }
    
                        StyledFlickable {
                            anchors.fill: parent
                            visible: !root.infoLoading && root.infoText.length > 0
                            contentWidth: width
                            contentHeight: infoBody.implicitHeight
                            clip: true
                            StyledText {
                                id: infoBody
                                width: parent.width
                                text: root.infoText
                                wrapMode: Text.Wrap
                                textFormat: Text.PlainText
                                font.family: Appearance.font.family.monospace
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Appearance.colors.colOnLayer1
                            }
                        }
                    }
                }
            }
        }
    }
}
