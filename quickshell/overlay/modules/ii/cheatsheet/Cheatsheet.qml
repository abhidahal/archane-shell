pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// archane: floating cheatsheet (Super+/), like the old archane cheatsheet window:
// a centered panel over the desktop with a Keybinds / Commands tab bar.
// Esc or a click outside closes it; Ctrl+Tab / Ctrl+PgUp/PgDn switch tabs.
// It reopens on the tab you used last (Persistent.states.cheatsheet.tabIndex).
//
// The window and both pages are built once, in the background at startup, and
// only shown/hidden afterwards: building the keybind rows on every press made
// it take ~1s to appear.
Scope {
    id: root

    property bool shown: false

    readonly property var tabs: [
        { icon: "keyboard", name: Translation.tr("Keybinds") },
        { icon: "terminal", name: Translation.tr("Commands") },
    ]
    property int tabIndex: Math.max(0, Math.min(tabs.length - 1, Persistent.states.cheatsheet.tabIndex ?? 0))
    function setTab(i) {
        root.tabIndex = (i + root.tabs.length) % root.tabs.length;
        Persistent.states.cheatsheet.tabIndex = root.tabIndex;
        Qt.callLater(root.focusCurrent);
    }
    function focusCurrent() { windowLoader.item?.focusCurrent(); }

    readonly property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]

    Connections {
        target: GlobalStates
        function onScreenLockedChanged() { if (GlobalStates.screenLocked) root.shown = false; }
    }

    Loader {
        id: windowLoader
        active: true
        asynchronous: true

        sourceComponent: PanelWindow {
            id: cheatsheetWindow
            screen: root.focusedScreen
            visible: root.shown
            color: "transparent"
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:cheatsheet"
            WlrLayershell.layer: WlrLayer.Overlay
            // OnDemand (not Exclusive) so the search fields take keyboard focus
            // without breaking the outside-click focus grab.
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            anchors { top: true; bottom: true; left: true; right: true }
            mask: Region { item: panel }

            // Side effects follow visibility, since the window is only hidden.
            onVisibleChanged: {
                if (visible) {
                    GlobalFocusGrab.addDismissable(cheatsheetWindow);
                    panel.scale = 1; panel.opacity = 1;
                    Qt.callLater(root.focusCurrent);
                } else {
                    GlobalFocusGrab.removeDismissable(cheatsheetWindow);
                    panel.scale = 0.97; panel.opacity = 0; // start point for the next show
                }
            }
            Component.onDestruction: GlobalFocusGrab.removeDismissable(cheatsheetWindow)
            Connections {
                target: GlobalFocusGrab
                function onDismissed() { root.shown = false; }
            }

            StyledRectangularShadow { target: panel }

            Rectangle {
                id: panel
                anchors.centerIn: parent
                width: Math.min(1440, cheatsheetWindow.width * 0.82)
                height: Math.min(860, cheatsheetWindow.height * 0.8)
                color: Appearance.colors.colLayer0
                border.width: 1
                border.color: Appearance.colors.colLayer0Border
                radius: Appearance.rounding.windowRounding

                // Quick scale/fade in on each show.
                scale: 0.97
                opacity: 0
                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                // Swallow clicks on the panel's own empty space.
                MouseArea { anchors.fill: parent; z: -1 }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        root.shown = false;
                        event.accepted = true;
                    } else if (event.modifiers & Qt.ControlModifier) {
                        if (event.key === Qt.Key_Tab || event.key === Qt.Key_PageDown) {
                            root.setTab(root.tabIndex + 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_PageUp) {
                            root.setTab(root.tabIndex - 1);
                            event.accepted = true;
                        }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 14

                    // Tab bar + close
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: Math.max(toolbar.implicitHeight, closeButton.implicitHeight)

                        Toolbar {
                            id: toolbar
                            anchors.centerIn: parent
                            enableShadow: false
                            ToolbarTabBar {
                                tabButtonList: root.tabs
                                currentIndex: root.tabIndex
                                onCurrentIndexChanged: if (currentIndex !== root.tabIndex) root.setTab(currentIndex)
                            }
                        }

                        RippleButton {
                            id: closeButton
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            implicitWidth: 40
                            implicitHeight: 40
                            buttonRadius: Appearance.rounding.full
                            onClicked: root.shown = false
                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                horizontalAlignment: Text.AlignHCenter
                                iconSize: Appearance.font.pixelSize.title
                                text: "close"
                            }
                        }
                    }

                    // Both pages stay alive; switching tabs only flips visibility.
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        CheatsheetKeybinds {
                            id: keysPage
                            anchors.fill: parent
                            visible: root.tabIndex === 0
                        }
                        CheatsheetCommands {
                            id: commandsPage
                            anchors.fill: parent
                            visible: root.tabIndex === 1
                        }
                    }
                }
            }

            function focusCurrent() {
                if (root.tabIndex === 1) commandsPage.focusSearch();
                else keysPage.focusSearch();
            }
        }
    }

    IpcHandler {
        target: "cheatsheet"
        function toggle(): void { root.shown = !root.shown }
        function open(): void { root.shown = true }
        function close(): void { root.shown = false }
        function keybinds(): void { root.setTab(0); root.shown = true }
        function commands(): void { root.setTab(1); root.shown = true }
    }

    GlobalShortcut {
        name: "cheatsheetToggle"
        description: "Toggles the floating keybind / command cheatsheet"
        onPressed: root.shown = !root.shown
    }
    GlobalShortcut {
        name: "cheatsheetOpen"
        description: "Opens the cheatsheet"
        onPressed: root.shown = true
    }
    GlobalShortcut {
        name: "cheatsheetClose"
        description: "Closes the cheatsheet"
        onPressed: root.shown = false
    }
}
