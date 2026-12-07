pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Services.Notifications
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// archane: one app's notifications as an end4-pC dashboard card. Used by the
// center notch's new-notification peek and its notification history.
DashboardCard {
    id: card

    required property var group // { appName, appIcon, notifications: [Notif], time }
    property bool popup: false
    property bool expanded: false

    readonly property var notifs: [...(group?.notifications ?? [])].sort((a, b) => b.time - a.time)
    readonly property int maxShown: popup ? 2 : (expanded ? notifs.length : 3)
    readonly property bool urgent: notifs.some(n => n.urgency == NotificationUrgency.Critical)
    readonly property var latest: notifs[0] ?? null

    tint: urgent ? Appearance.colors.colErrorContainer : Appearance.colors.colLayer1
    tintOpacity: 0.5
    implicitHeight: content.implicitHeight + 24
    travelY: -40

    function dismissAll() {
        Notifications.discardNotifications(card.notifs.map(n => n.notificationId));
    }

    ColumnLayout {
        id: content
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 12
        }
        spacing: 8

        // ── App header ──────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Layout.rightMargin: dismissButton.width + 4 // room for the corner close button
            spacing: 10

            NotificationAppIcon {
                implicitSize: 38
                appIcon: card.group?.appIcon ?? ""
                summary: card.latest?.summary ?? ""
                urgency: card.urgent ? NotificationUrgency.Critical : NotificationUrgency.Normal
                image: card.notifs.length === 1 ? (card.latest?.image ?? "") : ""
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    text: card.group?.appName || Translation.tr("Notification")
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.small
                    font.weight: Font.DemiBold
                    color: card.urgent ? Appearance.colors.colOnErrorContainer : Appearance.colors.colSubtext
                }
                StyledText {
                    text: NotificationUtils.getFriendlyNotifTimeString(card.latest?.time ?? 0)
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                    opacity: 0.8
                }
            }

            // "+N" chip: expand/collapse a long group (history only)
            RippleButton {
                visible: !card.popup && card.notifs.length > 3
                implicitHeight: 28
                implicitWidth: countRow.implicitWidth + 16
                buttonRadius: 14
                colBackground: Appearance.colors.colSecondaryContainer
                colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                onClicked: card.expanded = !card.expanded
                contentItem: RowLayout {
                    id: countRow
                    spacing: 2
                    StyledText {
                        Layout.leftMargin: 8
                        text: card.notifs.length
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                    MaterialSymbol {
                        Layout.rightMargin: 6
                        text: card.expanded ? "expand_less" : "expand_more"
                        iconSize: 16
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }
            }
        }

        // ── Notifications ───────────────────────────────────────────────
        Repeater {
            model: card.notifs.slice(0, card.maxShown)

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property var defaultAction: modelData.actions.find(a => a.identifier === "default") ?? null
                readonly property var buttons: modelData.actions.filter(a => a.identifier !== "default")
                readonly property bool showImage: modelData.image !== "" && card.notifs.length > 1

                Layout.fillWidth: true
                implicitHeight: rowContent.implicitHeight + 16
                radius: Appearance.rounding.normal
                color: rowHover.hovered
                    ? ColorUtils.transparentize(Appearance.colors.colLayer2Hover, 0.3)
                    : ColorUtils.transparentize(Appearance.colors.colLayer2, card.notifs.length > 1 ? 0.4 : 1)
                Behavior on color { ColorAnimation { duration: 120 } }

                HoverHandler { id: rowHover }
                TapHandler {
                    enabled: row.defaultAction !== null
                    onTapped: Notifications.attemptInvokeAction(row.modelData.notificationId, "default")
                }

                RowLayout {
                    id: rowContent
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                        leftMargin: 10
                        rightMargin: 8
                    }
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        StyledText {
                            Layout.fillWidth: true
                            text: row.modelData.summary
                            elide: Text.ElideRight
                            font.pixelSize: Appearance.font.pixelSize.normal
                            font.weight: Font.DemiBold
                            color: card.urgent ? Appearance.colors.colOnErrorContainer : Appearance.colors.colOnLayer1
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: NotificationUtils.processNotificationBody(row.modelData.body, row.modelData.appName || row.modelData.summary).replace(/\n/g, "<br/>")
                            textFormat: Text.StyledText
                            wrapMode: Text.Wrap
                            maximumLineCount: card.popup ? 3 : 5
                            elide: Text.ElideRight
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colSubtext
                            onLinkActivated: link => Qt.openUrlExternally(link)
                        }

                        Flow {
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            visible: row.buttons.length > 0
                            spacing: 6
                            Repeater {
                                model: row.buttons
                                delegate: RippleButton {
                                    required property var modelData
                                    implicitHeight: 30
                                    implicitWidth: actionText.implicitWidth + 24
                                    buttonRadius: 15
                                    colBackground: Appearance.colors.colSecondaryContainer
                                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                                    onClicked: Notifications.attemptInvokeAction(row.modelData.notificationId, modelData.identifier)
                                    contentItem: StyledText {
                                        id: actionText
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        text: modelData.text
                                        font.pixelSize: Appearance.font.pixelSize.small
                                        color: Appearance.colors.colOnSecondaryContainer
                                    }
                                }
                            }
                        }
                    }

                    Image {
                        visible: row.showImage
                        Layout.preferredWidth: 52
                        Layout.preferredHeight: 52
                        source: row.showImage ? row.modelData.image : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(104, 104)
                        asynchronous: true
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: 52
                                height: 52
                                radius: Appearance.rounding.small
                            }
                        }
                    }

                    // Per-notification dismiss, on hover (groups only)
                    RippleButton {
                        visible: card.notifs.length > 1
                        opacity: rowHover.hovered ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                        implicitWidth: 26
                        implicitHeight: 26
                        buttonRadius: 13
                        onClicked: Notifications.discardNotification(row.modelData.notificationId)
                        contentItem: MaterialSymbol {
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: "close"
                            iconSize: 15
                            color: Appearance.colors.colSubtext
                        }
                    }
                }
            }
        }

        StyledText {
            visible: card.notifs.length > card.maxShown
            text: Translation.tr("+%1 more").arg(card.notifs.length - card.maxShown)
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            Layout.leftMargin: 4
        }
    }


    // Close (dismiss this app's notifications): always the card's top-right corner
    RippleButton {
        id: dismissButton
        anchors {
            top: parent.top
            right: parent.right
            margins: 10
        }
        implicitWidth: 32
        implicitHeight: 32
        buttonRadius: 16
        onClicked: card.dismissAll()
        contentItem: MaterialSymbol {
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: "close"
            iconSize: 18
            color: card.urgent ? Appearance.colors.colOnErrorContainer : Appearance.colors.colSubtext
        }
        StyledToolTip { text: card.notifs.length > 1 ? Translation.tr("Dismiss all from this app") : Translation.tr("Dismiss") }
    }
}
