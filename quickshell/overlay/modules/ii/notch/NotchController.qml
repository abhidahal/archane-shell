import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common

// archane: notch shortcuts, IPC, and sidebar redirection.
//
// While the dynamic island is in the bar (GlobalStates.notchEnabled), anything
// that opens a sidebar - its keybind, a bar button, IPC - opens the notch
// instead: right sidebar → Quick settings, left sidebar → Tools. With the
// island off, sidebars behave exactly as in end4-pC.
Scope {
    id: root

    // Keep the PR-review service (polling + reminders) running while it's
    // enabled, not only while the notch's Reviews tab is open.
    readonly property bool reviewsActive: (Config.options.dev?.reviews?.enable ?? false) && DevReviews.cfg !== undefined

    Connections {
        target: GlobalStates
        function onSidebarRightOpenChanged() {
            if (!GlobalStates.sidebarRightOpen || !GlobalStates.notchEnabled) return;
            GlobalStates.sidebarRightOpen = false;
            GlobalStates.toggleNotch("quick");
        }
        function onSidebarLeftOpenChanged() {
            if (!GlobalStates.sidebarLeftOpen || !GlobalStates.notchEnabled) return;
            GlobalStates.sidebarLeftOpen = false;
            GlobalStates.toggleNotch("tools");
        }
        function onNotchOpenChanged() {
            if (!GlobalStates.notchOpen) GlobalStates.notchDetail = "";
        }
        function onNotchTabChanged() {
            GlobalStates.notchDetail = ""; // a detail belongs to the tab that opened it
        }
        function onNotchEnabledChanged() {
            if (!GlobalStates.notchEnabled) GlobalStates.notchOpen = false;
        }
    }

    IpcHandler {
        target: "notch"
        function open(tab: string): void { GlobalStates.openNotch(tab) }
        function toggle(tab: string): void { GlobalStates.toggleNotch(tab) }
        function close(): void { GlobalStates.notchOpen = false }
        // Notification history in the center notch
        function notifications(): void { GlobalStates.requestCenterNotifications("") }
        function clearNotifications(): void { Notifications.discardAllNotifications() }
        // Quick settings detail: wifi, bluetooth, output, input, nightLight, vpn, powerProfile, shaders
        function detail(name: string): void {
            // layout/power profile tiles live on Home; everything else on Quick
            GlobalStates.openNotch(["layout", "powerProfile"].includes(name) ? "home" : "quick");
            if (GlobalStates.notchOpen) GlobalStates.notchDetail = name;
        }
        function state(): string { return JSON.stringify({ enabled: GlobalStates.notchEnabled, open: GlobalStates.notchOpen, tab: GlobalStates.notchTab, detail: GlobalStates.notchDetail }) }
    }

    GlobalShortcut {
        name: "notchToggle"
        description: "Toggles the notch"
        onPressed: GlobalStates.toggleNotch("")
    }
    GlobalShortcut {
        name: "notchExpand"
        description: "Opens the notch"
        onPressed: GlobalStates.openNotch("")
    }
    GlobalShortcut {
        name: "notchCollapse"
        description: "Closes the notch"
        onPressed: GlobalStates.notchOpen = false
    }
    GlobalShortcut {
        name: "notchDashboard"
        description: "Toggles the notch dashboard tab"
        onPressed: GlobalStates.toggleNotch("home")
    }
    GlobalShortcut {
        name: "notchMediaTab"
        description: "Toggles the notch media tab"
        onPressed: GlobalStates.toggleNotch("media")
    }
    GlobalShortcut {
        name: "notchQuickSettingsTab"
        description: "Toggles the notch quick settings tab"
        onPressed: GlobalStates.toggleNotch("quick")
    }
    GlobalShortcut {
        name: "notchToolsTab"
        description: "Toggles the notch tools tab"
        onPressed: GlobalStates.toggleNotch("tools")
    }
    GlobalShortcut {
        name: "notchNotesTab"
        description: "Toggles the notch notes tab"
        onPressed: GlobalStates.toggleNotch("notes")
    }
    GlobalShortcut {
        name: "notchAiToggle"
        description: "Toggles AI chat in the notch"
        onPressed: GlobalStates.toggleNotch("ai")
    }
}
