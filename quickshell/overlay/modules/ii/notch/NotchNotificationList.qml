pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// archane: notification peek ("popup") and history for the center notch, as
// end4-pC dashboard cards grouped by app.
Item {
    id: root

    property bool popup: false
    signal closeRequested()

    // Escape closes the history (the notch holds keyboard focus while open)
    focus: !popup
    Keys.onEscapePressed: root.closeRequested()
    onVisibleChanged: if (visible && !popup) forceActiveFocus()

    readonly property var groups: popup ? Notifications.popupGroupsByAppName : Notifications.groupsByAppName
    readonly property var appNames: popup ? Notifications.popupAppNameList : Notifications.appNameList
    // For the notch to size the peek to its content
    readonly property real contentHeight: header.implicitHeight + 10 + list.contentHeight

    // Anchored rather than laid out, so the header always spans the full width
    // and the close button stays in the top-right corner (also when empty).
    Item {
        anchors.fill: parent

        RowLayout {
            id: header
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                rightMargin: closeButton.width + 10
            }
            spacing: 10

            MaterialShapeWrappedMaterialSymbol {
                shape: MaterialShape.Shape.Cookie6Sided
                text: root.popup ? "notifications_active" : (Notifications.silent ? "notifications_paused" : "notifications")
                iconSize: 20
                fill: 1
                padding: 7
                color: Appearance.colors.colPrimary
                colSymbol: Appearance.colors.colOnPrimary
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    text: root.popup ? Translation.tr("New notification") : Translation.tr("Notifications")
                    font.pixelSize: Appearance.font.pixelSize.larger
                    font.weight: Font.DemiBold
                    color: Appearance.colors.colOnLayer1
                }
                StyledText {
                    visible: !root.popup
                    text: Notifications.list.length === 0 ? Translation.tr("All caught up")
                        : Translation.tr("%1 from %2 apps").arg(Notifications.list.length).arg(root.appNames.length)
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                }
            }

            // History: Do Not Disturb + Clear all
            RippleButton {
                visible: !root.popup
                implicitHeight: 34
                implicitWidth: dndRow.implicitWidth + 20
                buttonRadius: 17
                toggled: Notifications.silent
                colBackground: Appearance.colors.colLayer2
                colBackgroundHover: Appearance.colors.colLayer2Hover
                colBackgroundToggled: Appearance.colors.colPrimary
                colBackgroundToggledHover: Appearance.colors.colPrimaryHover
                onClicked: Notifications.silent = !Notifications.silent
                contentItem: RowLayout {
                    id: dndRow
                    spacing: 6
                    MaterialSymbol {
                        Layout.leftMargin: 10
                        text: "do_not_disturb_on"
                        iconSize: 18
                        fill: Notifications.silent ? 1 : 0
                        color: Notifications.silent ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer2
                    }
                    StyledText {
                        Layout.rightMargin: 10
                        text: Translation.tr("Do not disturb")
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Notifications.silent ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer2
                    }
                }
            }
            RippleButton {
                visible: !root.popup && Notifications.list.length > 0
                implicitHeight: 34
                implicitWidth: clearRow.implicitWidth + 20
                buttonRadius: 17
                colBackground: Appearance.colors.colSecondaryContainer
                colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                onClicked: Notifications.discardAllNotifications()
                contentItem: RowLayout {
                    id: clearRow
                    spacing: 6
                    MaterialSymbol {
                        Layout.leftMargin: 10
                        text: "clear_all"
                        iconSize: 18
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                    StyledText {
                        Layout.rightMargin: 10
                        text: Translation.tr("Clear all")
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }
            }
        }

        RippleButton {
            id: closeButton
            anchors {
                top: parent.top
                right: parent.right
                topMargin: Math.max(0, (header.height - height) / 2)
            }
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

        ListView {
            id: list
            anchors {
                top: header.bottom
                topMargin: 10
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            clip: true
            spacing: 8
            visible: root.appNames.length > 0
            model: root.appNames
            interactive: contentHeight > height

            delegate: NotchNotificationCard {
                required property string modelData
                required property int index
                width: ListView.view.width
                group: root.groups[modelData]
                popup: root.popup
                animIndex: index
            }

            add: Transition {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180 }
            }
            displaced: Transition {
                NumberAnimation { properties: "y"; duration: 220; easing.type: Easing.OutCubic }
            }
        }

        // Empty history
        ColumnLayout {
            visible: !root.popup && Notifications.list.length === 0
            anchors {
                horizontalCenter: parent.horizontalCenter
                verticalCenter: list.verticalCenter
            }
            spacing: 6
            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                text: "notifications_off"
                iconSize: 48
                color: Appearance.colors.colSubtext
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Translation.tr("No notifications")
                color: Appearance.colors.colSubtext
            }
        }
    }
}
