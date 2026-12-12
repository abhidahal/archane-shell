import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.notch

PanelWindow {
    id: root
    property string mode: "" // "peek", "history", "dashboard", "picker", "session", "search" (archane notch), or closed
    property string shownMode: ""
    property real compactWidth: 130
    property color surfaceColor: Appearance.colors.colUiBackground
    property bool tabbedCenter: false
    signal closeRequested()

    readonly property bool atBottom: Config.options.bar.bottom
    readonly property bool dashboard: mode === "dashboard"
    readonly property bool picker: mode === "picker"
    readonly property bool session: mode === "session"
    readonly property bool search: mode === "search"
    readonly property bool interactive: mode === "history" || mode === "dashboard" || mode === "picker" || mode === "session" || search
    readonly property real expandedWidth: session ? 390
        : search ? Math.min(540, (root.screen?.width ?? 1920) - 80)
        : picker ? Math.min(680, (root.screen?.width ?? 1920) - 80)
        : dashboard ? Math.min(1440, (root.screen?.width ?? 1920) - 80) // one size for every tab
        : Math.min(520, Math.max(330, (root.screen?.width ?? 1920) - 40))
    // Tall detail dialogs (night light) get a taller notch while they're open.
    readonly property bool tallDetail: GlobalStates.notchDetail === "nightLight"
    readonly property real expandedHeight: dashboard ? (tallDetail ? Math.min(780, (root.screen?.height ?? 1080) * 0.85)
                                                                   : Math.min(660, (root.screen?.height ?? 1080) * 0.7))
        : mode === "session" ? Appearance.sizes.barHeight + 84 // fully opaque (see coverProgress)
        // search: grows with the results, never below fully opaque (see coverProgress)
        : mode === "search" ? Math.min((root.screen?.height ?? 1080) * 0.75,
                                       Math.max(Appearance.sizes.barHeight + 84, (searchLoader.item?.implicitHeight ?? 52) + 28))
        : mode === "picker" ? Math.min(520, (root.screen?.height ?? 1080) * 0.6)
        : mode === "history" ? Math.min(620, (root.screen?.height ?? 1080) * 0.7)
        : Math.min(420, Math.max(120, notifList.contentHeight + 28))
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
    // Dashboard/history own the keyboard while open (typing works at once,
    // Escape closes). Peeks never take focus.
    WlrLayershell.keyboardFocus: root.interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // While interactive the whole screen is clickable so a click outside the
    // notch closes it; otherwise only the notch itself takes input.
    mask: Region { item: root.interactive ? outsideClickCatcher : notchBody }

    // archane: explicit click-outside-to-close instead of HyprlandFocusGrab,
    // whose "cleared" also fires when another app merely requests focus, which
    // closed the notch on its own.
    MouseArea {
        id: outsideClickCatcher
        anchors.fill: parent
        enabled: root.interactive
        acceptedButtons: Qt.AllButtons
        onPressed: root.closeRequested()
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

        // Absorb clicks on the notch's own empty space so they don't reach
        // the outside-click catcher underneath.
        MouseArea {
            anchors.fill: parent
            z: -1
            acceptedButtons: Qt.AllButtons
        }

        Behavior on width {
            NumberAnimation { duration: 280; easing.type: Easing.InOutCubic }
        }
        Behavior on height {
            NumberAnimation { duration: 280; easing.type: Easing.InOutCubic }
        }

        // archane: notifications as dashboard cards (peek and history)
        NotchNotificationList {
            id: notifList
            anchors {
                fill: parent
                margins: 14
            }
            popup: root.shownMode === "peek"
            opacity: root.mode === "peek" || root.mode === "history" ? 1 : 0
            visible: opacity > 0 && (root.shownMode === "peek" || root.shownMode === "history")
            Behavior on opacity { NumberAnimation { duration: 170 } }
            onCloseRequested: root.closeRequested()
        }

        // archane: pick.sh picker (snippets, ssh, docker, tmux, files)
        Loader {
            anchors.fill: parent
            anchors.margins: 14
            active: root.shownMode === "picker"
            opacity: root.mode === "picker" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 170 } }
            sourceComponent: NotchPicker {
                onCloseRequested: root.closeRequested()
            }
        }

        // archane: launcher search (Alt+Space, clipboard, emoji, ...) in island mode
        Loader {
            id: searchLoader
            anchors.fill: parent
            anchors.margins: 14
            active: root.shownMode === "search"
            opacity: root.mode === "search" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 170 } }
            sourceComponent: NotchSearch {
                onCloseRequested: root.closeRequested()
            }
        }

        // archane: session actions (Super+Backspace)
        Loader {
            anchors.fill: parent
            anchors.margins: 14
            active: root.shownMode === "session"
            opacity: root.mode === "session" ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 170 } }
            sourceComponent: NotchSession {
                onCloseRequested: root.closeRequested()
            }
            onLoaded: item.forceActiveFocus()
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
