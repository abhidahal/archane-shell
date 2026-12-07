pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// archane: notch Notes. Edits pC's Notes service (the same notes as pC's
// desktop/overlay notes). Changes save automatically after a short pause.
Item {
    id: root

    required property Item pager
    property int staggerMs: 45

    property string selectedId: ""
    readonly property var notes: [...Notes.list].sort((a, b) => (b.createdAt ?? 0) - (a.createdAt ?? 0))
    readonly property var selected: notes.find(n => n.id === selectedId) ?? null

    function firstLine(text) {
        const line = (text ?? "").split("\n").find(l => l.trim().length > 0) ?? "";
        return line.trim().length > 0 ? line.trim() : Translation.tr("Empty note");
    }
    function newNote() {
        saveTimer.flush();
        root.selectedId = Notes.addNote("", []);
        editor.forceActiveFocus();
    }

    // Select the newest note once notes have loaded (they may load after this page)
    Component.onCompleted: if (notes.length > 0) selectedId = notes[0].id
    onNotesChanged: if (selectedId === "" && notes.length > 0) selectedId = notes[0].id
    onSelectedChanged: {
        if (editor.loadedId === selectedId) return;
        saveTimer.flush();
        editor.loadedId = selectedId;
        editor.text = selected?.content ?? "";
    }

    Timer {
        id: saveTimer
        interval: 600
        property string noteId: ""
        function flush() {
            if (!running) return;
            stop();
            triggered();
        }
        onTriggered: if (noteId !== "") Notes.updateNote(noteId, editor.text)
    }

    RowLayout {
        anchors.fill: parent
        spacing: 12

        DashboardCard {
            Layout.fillHeight: true
            Layout.preferredWidth: 260
            pager: root.pager
            staggerMs: root.staggerMs
            animIndex: 0
            travelX: -300
            clip: true

            // Empty state, centered on the card
            EmptyState {
                anchors.centerIn: parent
                visible: root.notes.length === 0
                icon: "note_stack"
                text: Translation.tr("No notes yet")
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    StyledText {
                        Layout.fillWidth: true
                        text: Translation.tr("Notes")
                        font.pixelSize: Appearance.font.pixelSize.larger
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colOnLayer1
                    }
                    RippleButton {
                        implicitWidth: 36
                        implicitHeight: 36
                        buttonRadius: 18
                        colBackground: Appearance.colors.colPrimary
                        colBackgroundHover: Appearance.colors.colPrimaryHover
                        onClicked: root.newNote()
                        contentItem: MaterialSymbol {
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: "add"
                            iconSize: 20
                            color: Appearance.colors.colOnPrimary
                        }
                        StyledToolTip { text: Translation.tr("New note") }
                    }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: root.notes

                    delegate: RippleButton {
                        id: row
                        required property var modelData
                        readonly property bool current: modelData.id === root.selectedId
                        width: ListView.view.width
                        implicitHeight: 52
                        buttonRadius: Appearance.rounding.normal
                        toggled: current
                        colBackground: "transparent"
                        colBackgroundToggled: Appearance.colors.colSecondaryContainer
                        colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
                        onClicked: root.selectedId = modelData.id

                        contentItem: ColumnLayout {
                            spacing: 0
                            StyledText {
                                Layout.fillWidth: true
                                Layout.leftMargin: 10
                                text: root.firstLine(row.modelData.content)
                                elide: Text.ElideRight
                                font.weight: Font.DemiBold
                                color: row.current ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer1
                            }
                            StyledText {
                                Layout.fillWidth: true
                                Layout.leftMargin: 10
                                text: new Date(row.modelData.createdAt ?? 0).toLocaleDateString(Qt.locale(), Locale.ShortFormat)
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Appearance.colors.colSubtext
                            }
                        }
                    }

                }
            }
        }

        DashboardCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            pager: root.pager
            staggerMs: root.staggerMs
            animIndex: 1
            travelX: 300
            clip: true

            // Empty state, centered on the card
            EmptyState {
                anchors.centerIn: parent
                visible: root.selected === null
                icon: "sticky_note_2"
                text: root.notes.length === 0 ? Translation.tr("Create a note with +") : Translation.tr("Select a note")
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    visible: root.selected !== null
                    StyledText {
                        Layout.fillWidth: true
                        text: root.selected ? root.firstLine(editor.text) : ""
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.pixelSize.larger
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colOnLayer1
                    }
                    RippleButton {
                        implicitWidth: 36
                        implicitHeight: 36
                        buttonRadius: 18
                        onClicked: {
                            saveTimer.stop();
                            const id = root.selectedId;
                            const next = root.notes.find(n => n.id !== id);
                            root.selectedId = next?.id ?? "";
                            Notes.deleteNote(id);
                        }
                        contentItem: MaterialSymbol {
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: "delete"
                            iconSize: 20
                            color: Appearance.colors.colSubtext
                        }
                        StyledToolTip { text: Translation.tr("Delete note") }
                    }
                }

                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.selected !== null

                    StyledTextArea {
                        id: editor
                        property string loadedId: ""
                        wrapMode: TextEdit.Wrap
                        placeholderText: Translation.tr("Write something…")
                        background: null
                        onTextChanged: {
                            if (loadedId === "" || text === (root.selected?.content ?? "")) return;
                            saveTimer.noteId = loadedId;
                            saveTimer.restart();
                        }
                    }
                }

            }
        }
    }

    component EmptyState: Column {
        property string icon: ""
        property string text: ""
        spacing: 8
        MaterialSymbol {
            anchors.horizontalCenter: parent.horizontalCenter
            text: parent.icon
            iconSize: 48
            color: Appearance.colors.colSubtext
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: parent.text
            color: Appearance.colors.colSubtext
        }
    }
}
