// Modal dialog for adding a new snippet to ~/.local/state/quickshell/user/snippets.json.
// Opened via `qs -c archane ipc call snippetEditor open` from snippet-expander.sh's
// "+ New snippet..." entry. Self-contained: reads the file, appends, writes back.

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root

    property var _snippets: []
    property bool _dirty: false
    // Original name of the snippet being edited. Empty when creating a new one.
    // Save replaces the record whose name matched this (allows renaming); otherwise appends.
    property string _editingName: ""
    // Deferred edit target - set by edit() before reload, consumed in FileView.onLoaded.
    property string _pendingEditTarget: ""

    function open() {
        nameField.text = ""
        bodyField.text = ""
        modeSwitch.checked = false
        root._editingName = ""
        root._pendingEditTarget = ""
        root._dirty = false
        snippetsFileView.reload()
        GlobalStates.snippetEditorOpen = true
        Qt.callLater(() => nameField.forceActiveFocus())
    }

    function edit(name) {
        // Populate fields after reload completes (see snippetsFileView.onLoaded).
        nameField.text = ""
        bodyField.text = ""
        modeSwitch.checked = false
        root._editingName = ""
        root._pendingEditTarget = name
        root._dirty = false
        snippetsFileView.reload()
        GlobalStates.snippetEditorOpen = true
    }

    function close() {
        GlobalStates.snippetEditorOpen = false
    }

    function save() {
        const name = nameField.text.trim()
        const body = bodyField.text
        if (name.length === 0 || body.length === 0) return

        const record = { "name": name, "body": body }
        if (modeSwitch.checked) record.mode = "clipboard"

        const list = Array.isArray(root._snippets) ? root._snippets.slice(0) : []
        if (root._editingName.length > 0) {
            const idx = list.findIndex(s => s && s.name === root._editingName)
            if (idx >= 0) list[idx] = record
            else list.push(record)
        } else {
            list.push(record)
        }
        root._snippets = list
        root._dirty = true
        snippetsFileView.setText(JSON.stringify({ "snippets": list }, null, 2))
        root.close()
    }

    function insertPlaceholder(token) {
        bodyField.insert(bodyField.cursorPosition, token)
        bodyField.forceActiveFocus()
    }

    Component.onCompleted: {
        // Ensure parent dir exists before FileView tries to write.
        Quickshell.execDetached(["mkdir", "-p", `${Directories.state}/user`.replace("file://", "")])
    }

    FileView {
        id: snippetsFileView
        path: Qt.resolvedUrl(Directories.snippetsPath)
        blockLoading: true
        onLoaded: {
            try {
                const parsed = JSON.parse(snippetsFileView.text())
                root._snippets = Array.isArray(parsed?.snippets) ? parsed.snippets : []
            } catch (_) {
                root._snippets = []
            }
            if (root._pendingEditTarget.length > 0) {
                const target = root._pendingEditTarget
                root._pendingEditTarget = ""
                const record = root._snippets.find(s => s && s.name === target)
                if (record) {
                    nameField.text = record.name || ""
                    bodyField.text = record.body || ""
                    modeSwitch.checked = (record.mode === "clipboard")
                    root._editingName = target
                }
                Qt.callLater(() => nameField.forceActiveFocus())
            }
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) root._snippets = []
        }
    }

    IpcHandler {
        target: "snippetEditor"
        function open(): void { root.open() }
        function close(): void { root.close() }
        function edit(name: string): void { root.edit(name) }
    }

    PanelWindow {
        id: panelWindow
        visible: GlobalStates.snippetEditorOpen
        WlrLayershell.namespace: "quickshell:snippetEditor"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: GlobalStates.snippetEditorOpen
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.None
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }

        Rectangle {
            anchors.fill: parent
            color: Appearance.colors.colScrim
            opacity: GlobalStates.snippetEditorOpen ? 1 : 0
            Behavior on opacity {
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
            }
            MouseArea { anchors.fill: parent; onClicked: root.close() }
        }

        Rectangle {
            id: panel
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Math.max(120, parent.height * 0.14)
            implicitWidth: 640
            implicitHeight: dialogColumn.implicitHeight + 32
            radius: Appearance.rounding.large
            color: Appearance.m3colors.m3surfaceContainerHigh
            border.width: 1
            border.color: Appearance.colors.colOutlineVariant

            ColumnLayout {
                id: dialogColumn
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                StyledText {
                    color: Appearance.m3colors.m3onSurface
                    font.pixelSize: Appearance.font.pixelSize.larger
                    text: root._editingName.length > 0
                        ? Translation.tr("Edit snippet")
                        : Translation.tr("New snippet")
                }

                MaterialTextField {
                    id: nameField
                    Layout.fillWidth: true
                    placeholderText: Translation.tr("Name (e.g. email)")
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) { root.close(); event.accepted = true }
                        else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && event.modifiers === Qt.NoModifier) {
                            bodyField.forceActiveFocus(); event.accepted = true
                        }
                    }
                }

                ScrollView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 200
                    clip: true
                    ScrollBar.vertical.policy: ScrollBar.AsNeeded

                    MaterialTextArea {
                        id: bodyField
                        anchors.fill: parent
                        placeholderText: Translation.tr("Body - {{clip}} {{date}} {{time}} {{monthday}} {{cursor}}")
                        wrapMode: TextEdit.Wrap
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Escape) { root.close(); event.accepted = true }
                            else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && event.modifiers & Qt.ControlModifier) {
                                root.save(); event.accepted = true
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    StyledText {
                        text: Translation.tr("Insert:")
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smaller
                    }
                    Repeater {
                        model: ["{{clip}}", "{{date}}", "{{time}}", "{{monthday}}", "{{cursor}}"]
                        delegate: DialogButton {
                            required property string modelData
                            buttonText: modelData
                            onClicked: root.insertPlaceholder(modelData)
                        }
                    }
                    Item { Layout.fillWidth: true }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    StyledText {
                        text: Translation.tr("Copy to clipboard on expand")
                        color: Appearance.m3colors.m3onSurface
                        font.pixelSize: Appearance.font.pixelSize.small
                    }
                    StyledText {
                        text: Translation.tr("(otherwise typed via wtype)")
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smaller
                    }
                    Item { Layout.fillWidth: true }
                    StyledSwitch {
                        id: modeSwitch
                        checked: false
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignRight
                    spacing: 6
                    StyledText {
                        Layout.fillWidth: true
                        text: Translation.tr("Ctrl+Enter to save · Esc to cancel")
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smaller
                    }
                    DialogButton {
                        buttonText: Translation.tr("Cancel")
                        onClicked: root.close()
                    }
                    DialogButton {
                        buttonText: Translation.tr("Save")
                        enabled: nameField.text.trim().length > 0 && bodyField.text.length > 0
                        onClicked: root.save()
                    }
                }
            }
        }
    }
}
