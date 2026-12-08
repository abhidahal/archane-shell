pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// archane: the shared pick.sh picker (snippets, ssh, docker, tmux, files) as
// the center notch's "picker" mode, in end4-pC's dashboard style. Picker.qml
// owns IPC and the FIFO answer; this handles search and selection.
// fuzzel is only used by pick.sh when the shell isn't running.
Item {
    id: root
    readonly property var picker: GlobalStates.pickerController
    signal closeRequested()

    function move(delta) {
        if (!picker) return;
        const n = picker.filteredIndices.length;
        if (n === 0) return;
        picker.currentIndex = Math.max(0, Math.min(n - 1, picker.currentIndex + delta));
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        // Header: prompt, match count, close (top-right)
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            MaterialShapeWrappedMaterialSymbol {
                shape: MaterialShape.Shape.Cookie6Sided
                text: "manage_search"
                iconSize: 20
                fill: 1
                padding: 7
                color: Appearance.colors.colPrimary
                colSymbol: Appearance.colors.colOnPrimary
            }
            StyledText {
                Layout.fillWidth: true
                text: (root.picker?.prompt ?? "").replace(/[>:\s]+$/, "") || Translation.tr("Pick")
                elide: Text.ElideRight
                font.pixelSize: Appearance.font.pixelSize.larger
                font.weight: Font.DemiBold
                color: Appearance.colors.colOnLayer1
            }
            Rectangle {
                implicitHeight: 26
                implicitWidth: countText.implicitWidth + 16
                radius: 13
                color: Appearance.colors.colSecondaryContainer
                StyledText {
                    id: countText
                    anchors.centerIn: parent
                    text: `${root.picker?.filteredIndices.length ?? 0} / ${root.picker?.items.length ?? 0}`
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.features: { "tnum": 1 }
                    color: Appearance.colors.colOnSecondaryContainer
                }
            }
            RippleButton {
                implicitWidth: 34
                implicitHeight: 34
                buttonRadius: 17
                onClicked: root.closeRequested()
                contentItem: MaterialSymbol {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "close"
                    iconSize: 20
                    color: Appearance.colors.colSubtext
                }
            }
        }

        // Search
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 44
            radius: 22
            color: Appearance.colors.colLayer2
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 8
                MaterialSymbol {
                    text: "search"
                    iconSize: 20
                    color: Appearance.colors.colSubtext
                }
                StyledTextInput {
                    id: searchField
                    Layout.fillWidth: true
                    focus: true
                    clip: true
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer2
                    text: root.picker?.query ?? ""
                    onTextChanged: if (root.picker && root.picker.query !== text) root.picker.query = text
                    Keys.onPressed: event => {
                        switch (event.key) {
                        case Qt.Key_Escape: root.closeRequested(); break;
                        case Qt.Key_Return:
                        case Qt.Key_Enter: root.picker?.confirm(); break;
                        case Qt.Key_Down: root.move(1); break;
                        case Qt.Key_Up: root.move(-1); break;
                        case Qt.Key_Tab: root.move(1); break;
                        case Qt.Key_Backtab: root.move(-1); break;
                        case Qt.Key_PageDown: root.move(8); break;
                        case Qt.Key_PageUp: root.move(-8); break;
                        default: return;
                        }
                        event.accepted = true;
                    }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: searchField.text.length === 0
                        text: Translation.tr("Type to filter")
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.normal
                    }
                }
            }
        }

        // Results
        DashboardCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            travelY: 30
            clip: true

            ListView {
                id: list
                anchors.fill: parent
                anchors.margins: 6
                clip: true
                spacing: 2
                model: root.picker?.filteredIndices ?? []
                currentIndex: root.picker?.currentIndex ?? 0
                onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)
                highlightFollowsCurrentItem: false

                delegate: Rectangle {
                    id: row
                    required property int index
                    required property int modelData
                    readonly property var item: root.picker?.items[modelData]
                    readonly property bool isCurrent: root.picker?.currentIndex === index
                    width: ListView.view?.width ?? 0
                    implicitHeight: 40
                    radius: Appearance.rounding.normal
                    color: isCurrent ? Appearance.colors.colSecondaryContainer : "transparent"
                    Behavior on color { ColorAnimation { duration: 90 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 10
                        StyledText {
                            Layout.fillWidth: true
                            text: row.item?.label ?? ""
                            elide: Text.ElideRight
                            color: row.isCurrent ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer1
                        }
                        StyledText {
                            visible: !!row.item?.subtitle
                            text: row.item?.subtitle ?? ""
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colSubtext
                        }
                        MaterialSymbol {
                            visible: row.isCurrent
                            text: "keyboard_return"
                            iconSize: 16
                            color: Appearance.colors.colOnSecondaryContainer
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: if (root.picker) root.picker.currentIndex = row.index
                        onClicked: root.picker?.confirm()
                    }
                }

                Column {
                    anchors.centerIn: parent
                    visible: (root.picker?.filteredIndices.length ?? 0) === 0
                    spacing: 6
                    MaterialSymbol {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "search_off"
                        iconSize: 40
                        color: Appearance.colors.colSubtext
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: (root.picker?.items.length ?? 0) === 0 ? Translation.tr("Nothing to pick") : Translation.tr("No match")
                        color: Appearance.colors.colSubtext
                    }
                }
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignRight
            text: Translation.tr("↑↓ move · Enter choose · Esc cancel")
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
        }
    }

    Component.onCompleted: Qt.callLater(() => searchField.forceActiveFocus())
}
