import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight.notifications
import qs.modules.ii.notch

PanelWindow {
    id: root
    property string mode: "" // "peek", "history", "dashboard" (archane notch), or closed
    property string shownMode: ""
    property real compactWidth: 130
    property color surfaceColor: Appearance.colors.colUiBackground
    property bool tabbedCenter: false
    signal closeRequested()

    readonly property bool atBottom: Config.options.bar.bottom
    readonly property bool dashboard: mode === "dashboard"
    readonly property bool interactive: mode === "history" || mode === "dashboard"
    readonly property real expandedWidth: dashboard ? Math.min(1060, (root.screen?.width ?? 1920) - 80)
        : Math.min(470, Math.max(330, (root.screen?.width ?? 1920) - 40))
    readonly property real expandedHeight: dashboard ? Math.min(600, (root.screen?.height ?? 1080) * 0.7)
        : mode === "history" ? Math.min(450, (root.screen?.height ?? 1080) * 0.65)
        : Math.min(390, Math.max(160, peekList.contentHeight + 94))
    // Follow the actual height animation, so the bar and popup exchange their
    // content at the same point on both the opening and closing paths.
    readonly property real coverProgress: root.visible
        ? Math.max(0, Math.min(1, (notchBody.height - Appearance.sizes.barHeight - 12) / 72)) : 0

    onModeChanged: {
        if (mode !== "") {
            hideDelay.stop()
            shownMode = mode
        } else if (shownMode !== "") {
            hideDelay.restart()
        }
    }
    Component.onCompleted: {
        if (mode !== "") shownMode = mode
    }

    Timer {
        id: hideDelay
        interval: 290
        onTriggered: root.shownMode = ""
    }

    visible: shownMode !== "" && !GlobalStates.screenLocked
    color: "transparent"
    implicitHeight: root.screen?.height ?? 1080
    anchors {
        top: !root.atBottom
        bottom: root.atBottom
        left: true
        right: true
    }
    // The bar claims this edge as an exclusive zone. Overlay surfaces are still
    // placed after that zone, so pull this window back over the bar itself.
    margins {
        top: !root.atBottom ? -Appearance.sizes.barHeight : 0
        bottom: root.atBottom ? -Appearance.sizes.barHeight : 0
    }
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:centerNotifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.interactive ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region { item: notchBody }

    HyprlandFocusGrab {
        active: root.visible && root.interactive
        windows: [root]
        onCleared: root.closeRequested()
    }

    Rectangle {
        id: notchBody
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: !root.atBottom ? parent.top : undefined
        anchors.bottom: root.atBottom ? parent.bottom : undefined
        width: root.mode === "" ? root.compactWidth : root.expandedWidth
        height: root.mode === "" ? Appearance.sizes.barHeight : root.expandedHeight
        color: root.surfaceColor
        opacity: root.coverProgress
        radius: root.tabbedCenter && root.mode === "" ? Appearance.rounding.screenRounding : Appearance.rounding.windowRounding
        topLeftRadius: root.atBottom ? radius : 0
        topRightRadius: root.atBottom ? radius : 0
        bottomLeftRadius: root.atBottom ? 0 : radius
        bottomRightRadius: root.atBottom ? 0 : radius
        clip: true

        Behavior on width {
            NumberAnimation { duration: 280; easing.type: Easing.InOutCubic }
        }
        Behavior on height {
            NumberAnimation { duration: 280; easing.type: Easing.InOutCubic }
        }

        ColumnLayout {
            anchors {
                fill: parent
                margins: 14
            }
            spacing: 10
            opacity: root.mode === "peek" || root.mode === "history" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 170 } }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                MaterialSymbol {
                    text: root.mode === "history" ? "notifications" : "notifications_active"
                    iconSize: 20
                    color: Appearance.colors.colPrimary
                }
                StyledText {
                    Layout.fillWidth: true
                    text: root.mode === "history" ? Translation.tr("Notifications") : Translation.tr("New notification")
                    font.pixelSize: Appearance.font.pixelSize.normal
                    font.weight: Font.DemiBold
                    color: Appearance.colors.colOnLayer1
                }
                StyledText {
                    visible: root.mode === "history"
                    text: Notifications.list.length
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colSubtext
                }
                MaterialSymbol {
                    text: "close"
                    iconSize: 18
                    color: Appearance.colors.colSubtext
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.closeRequested()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Appearance.colors.colOutlineVariant
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                NotificationListView {
                    id: peekList
                    anchors.fill: parent
                    visible: root.mode === "peek"
                    popup: true
                }

                NotificationList {
                    anchors.fill: parent
                    visible: root.mode === "history"
                }
            }
        }

        // archane: notch dashboard (rail + pages), kept alive through the close animation
        Loader {
            anchors.fill: parent
            active: root.shownMode === "dashboard"
            opacity: root.mode === "dashboard" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 170 } }
            sourceComponent: NotchDashboard {}
            onLoaded: item.forceActiveFocus()
        }
    }

    RoundCorner {
        visible: root.tabbedCenter && root.shownMode !== ""
        opacity: root.coverProgress
        anchors.right: notchBody.left
        anchors.top: !root.atBottom ? notchBody.top : undefined
        anchors.bottom: root.atBottom ? notchBody.bottom : undefined
        implicitSize: Appearance.rounding.screenRounding
        color: root.surfaceColor
        glass: true
        corner: root.atBottom ? RoundCorner.CornerEnum.BottomRight : RoundCorner.CornerEnum.TopRight
    }

    RoundCorner {
        visible: root.tabbedCenter && root.shownMode !== ""
        opacity: root.coverProgress
        anchors.left: notchBody.right
        anchors.top: !root.atBottom ? notchBody.top : undefined
        anchors.bottom: root.atBottom ? notchBody.bottom : undefined
        implicitSize: Appearance.rounding.screenRounding
        color: root.surfaceColor
        glass: true
        corner: root.atBottom ? RoundCorner.CornerEnum.BottomLeft : RoundCorner.CornerEnum.TopLeft
    }
}
