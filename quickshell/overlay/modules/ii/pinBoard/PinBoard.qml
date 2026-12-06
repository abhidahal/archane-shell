import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root

    readonly property var currentScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    property var lockedScreen: null
    property real popupWidth: 500
    property real popupHeight: 430
    property real popupX: 20
    property real popupY: 20
    property bool fileExplorerOpen: false
    property real fileExplorerWidth: 620
    property real fileExplorerHeight: 480
    property real fileExplorerX: 20
    property real fileExplorerY: 20

    function clamp(val, low, high) {
        return Math.max(low, Math.min(val, high))
    }

    function showNearCursor(globalX, globalY) {
        root.lockedScreen = root.currentScreen

        const monitorX = Number(Hyprland.focusedMonitor?.x) || 0
        const monitorY = Number(Hyprland.focusedMonitor?.y) || 0
        const screenWidth = Number(root.lockedScreen?.width) || 1920
        const screenHeight = Number(root.lockedScreen?.height) || 1080
        const margin = 12

        const localX = globalX - monitorX + 14
        const localY = globalY - monitorY + 14

        root.popupX = clamp(localX, margin, Math.max(margin, screenWidth - root.popupWidth - margin))
        root.popupY = clamp(localY, margin, Math.max(margin, screenHeight - root.popupHeight - margin))

        GlobalStates.pinBoardOpen = true
    }

    function toggle() {
        if (GlobalStates.pinBoardOpen) {
            GlobalStates.pinBoardOpen = false
            root.fileExplorerOpen = false
            return
        }

        cursorPosProc.capture()
    }

    function openFileExplorer() {
        root.lockedScreen = root.currentScreen
        const screenWidth = Number(root.lockedScreen?.width) || 1920
        const screenHeight = Number(root.lockedScreen?.height) || 1080
        const margin = 12
        const desiredX = root.popupX + root.popupWidth + margin
        const desiredY = root.popupY

        root.fileExplorerX = clamp(desiredX, margin, Math.max(margin, screenWidth - root.fileExplorerWidth - margin))
        root.fileExplorerY = clamp(desiredY, margin, Math.max(margin, screenHeight - root.fileExplorerHeight - margin))
        root.fileExplorerOpen = true
    }

    Process {
        id: cursorPosProc
        property int cursorX: 0
        property int cursorY: 0

        function capture() {
            command = ["hyprctl", "cursorpos"]
            running = true
        }

        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(",")
                cursorPosProc.cursorX = parseInt(parts[0]) || 0
                cursorPosProc.cursorY = parseInt(parts[1]) || 0
                root.showNearCursor(cursorPosProc.cursorX, cursorPosProc.cursorY)
            }
        }
    }

    Loader {
        id: pinsLoader
        active: GlobalStates.pinBoardOpen

        sourceComponent: PanelWindow {
            id: panelWindow
            visible: true
            screen: root.lockedScreen

            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            implicitWidth: root.popupWidth
            implicitHeight: root.popupHeight
            color: "transparent"
            WlrLayershell.namespace: "quickshell:pinBoard"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

            anchors {
                top: true
                left: true
            }

            margins {
                top: root.popupY
                left: root.popupX
            }

            mask: Region {
                item: content
            }

            Component.onCompleted: {
                GlobalFocusGrab.addDismissable(panelWindow)
            }
            Component.onDestruction: {
                GlobalFocusGrab.removeDismissable(panelWindow)
            }

            Connections {
                target: GlobalFocusGrab
                function onDismissed() {
                    if (content.draggingPin)
                        return
                    GlobalStates.pinBoardOpen = false
                }
            }

            StyledRectangularShadow {
                target: content
                radius: (content && content.radius !== undefined) ? content.radius : Appearance.rounding.normal
                // Blurred layer + ignore_alpha renders the shadow ring as a
                // bright square-edged halo when transparency is on.
                visible: !(Config.options.appearance.transparency.enable ?? false)
            }

            PinBoardPopupContent {
                id: content
                anchors.fill: parent
                focus: true
                onCloseRequested: GlobalStates.pinBoardOpen = false
                onOpenExplorerRequested: root.openFileExplorer()
            }
        }
    }

    Loader {
        id: fileExplorerLoader
        active: root.fileExplorerOpen

        sourceComponent: PanelWindow {
            id: fileExplorerWindow
            visible: true
            screen: root.lockedScreen

            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            implicitWidth: root.fileExplorerWidth
            implicitHeight: root.fileExplorerHeight
            color: "transparent"
            WlrLayershell.namespace: "quickshell:pinBoardExplorer"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

            anchors {
                top: true
                left: true
            }

            margins {
                top: root.fileExplorerY
                left: root.fileExplorerX
            }

            mask: Region {
                item: explorerContent
            }

            Component.onCompleted: {
                GlobalFocusGrab.addDismissable(fileExplorerWindow)
            }
            Component.onDestruction: {
                GlobalFocusGrab.removeDismissable(fileExplorerWindow)
            }

            Connections {
                target: GlobalFocusGrab
                function onDismissed() {
                    root.fileExplorerOpen = false
                }
            }

            StyledRectangularShadow {
                target: explorerContent
                radius: explorerContent.radius
                visible: !(Config.options.appearance.transparency.enable ?? false)
            }

            PinBoardFileExplorerContent {
                id: explorerContent
                anchors.fill: parent
                focus: true
                onCloseRequested: root.fileExplorerOpen = false
            }
        }
    }

    IpcHandler {
        target: "pinBoard"

        function toggle(): void {
            root.toggle()
        }

        function open(): void {
            if (!GlobalStates.pinBoardOpen)
                cursorPosProc.capture()
        }

        function close(): void {
            GlobalStates.pinBoardOpen = false
        }
    }

    GlobalShortcut {
        name: "pinBoardToggle"
        description: "Toggle Pin Board popup"
        onPressed: root.toggle()
    }

    GlobalShortcut {
        name: "pinBoardOpen"
        description: "Open Pin Board popup"
        onPressed: {
            if (!GlobalStates.pinBoardOpen)
                cursorPosProc.capture()
        }
    }

    GlobalShortcut {
        name: "pinBoardClose"
        description: "Close Pin Board popup"
        onPressed: {
            GlobalStates.pinBoardOpen = false
        }
    }
}
