pragma ComponentBehavior: Bound
import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// archane: session actions in the center notch (Super+Backspace).
// Ordered from harmless to destructive, in gapped groups:
//   Task Manager | Lock  Sleep  Hibernate | Logout  Firmware  Reboot | Shutdown
// Opens on Lock (most used, harmless). Left/Right (or Tab) move and stop at the
// ends instead of wrapping, so overshooting from Lock can never land on
// Shutdown. Home/End jump to the ends, Enter/Space activates, Escape closes.
Item {
    id: root
    signal closeRequested()

    implicitWidth: actions.implicitWidth
    implicitHeight: actions.implicitHeight + label.implicitHeight + 8
    readonly property int defaultIndex: 1 // Lock
    property int selectedIndex: defaultIndex
    focus: true

    // groupStart: a wider gap opens before this action.
    readonly property var entries: [
        { id: "taskManager", icon: "browse_activity", label: Translation.tr("Task Manager") },
        { id: "lock", icon: "lock", label: Translation.tr("Lock"), groupStart: true },
        { id: "sleep", icon: "dark_mode", label: Translation.tr("Sleep") },
        { id: "hibernate", icon: "downloading", label: Translation.tr("Hibernate") },
        { id: "logout", icon: "logout", label: Translation.tr("Logout"), groupStart: true, warn: true },
        { id: "firmware", icon: "settings_applications", label: Translation.tr("Reboot to firmware settings"), warn: true },
        { id: "reboot", icon: "restart_alt", label: Translation.tr("Reboot"), warn: true },
        { id: "shutdown", icon: "power_settings_new", label: Translation.tr("Shutdown"), groupStart: true, warn: true }
    ]
    readonly property real groupGap: 14
    readonly property string warning: (SessionWarnings.downloadRunning
            ? Translation.tr("There might be a download in progress. Check your Downloads folder.") : "")
        + (SessionWarnings.downloadRunning && SessionWarnings.packageManagerRunning ? "  ·  " : "")
        + (SessionWarnings.packageManagerRunning ? Translation.tr("Your package manager is running") : "")

    function activate(index) {
        GlobalStates.notchSessionOpen = false;
        switch (entries[index].id) {
        case "taskManager": Session.launchTaskManager(); break;
        case "lock": Session.lock(); break;
        case "sleep": Session.suspend(); break;
        case "hibernate": Session.hibernate(); break;
        case "logout": Session.logout(); break;
        case "firmware": Session.rebootToFirmware(); break;
        case "reboot": Session.reboot(); break;
        case "shutdown": Session.poweroff(); break;
        }
    }

    Component.onCompleted: Qt.callLater(() => root.forceActiveFocus())
    onVisibleChanged: if (visible) Qt.callLater(() => root.forceActiveFocus())
    Connections {
        target: GlobalStates
        function onNotchSessionOpenChanged() {
            if (GlobalStates.notchSessionOpen) {
                root.selectedIndex = root.defaultIndex;
                Qt.callLater(() => root.forceActiveFocus());
            }
        }
    }

    Keys.onPressed: event => {
        const n = entries.length;
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab || event.key === Qt.Key_H) {
            selectedIndex = Math.max(0, selectedIndex - 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab || event.key === Qt.Key_L) {
            selectedIndex = Math.min(n - 1, selectedIndex + 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Home) {
            selectedIndex = 0;
            event.accepted = true;
        } else if (event.key === Qt.Key_End) {
            selectedIndex = n - 1;
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            activate(selectedIndex);
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape) {
            root.closeRequested();
            event.accepted = true;
        }
    }

    Row {
        id: actions
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -(label.implicitHeight + 8) / 2
        spacing: 5
        Repeater {
            model: root.entries
            delegate: Item {
                id: slot
                required property var modelData
                required property int index
                implicitWidth: actionButton.implicitWidth
                    + (slot.modelData.groupStart && slot.index > 0 ? root.groupGap : 0)
                implicitHeight: actionButton.implicitHeight

            RippleButton {
                id: actionButton
                readonly property var modelData: slot.modelData
                readonly property int index: slot.index
                anchors.right: parent.right
                implicitWidth: 34
                implicitHeight: 34
                buttonRadius: Appearance.rounding.full
                toggled: root.selectedIndex === index
                onHoveredChanged: if (hovered) root.selectedIndex = index
                onClicked: root.activate(index)

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: actionButton.modelData.icon
                    iconSize: 19
                    color: root.selectedIndex === actionButton.index
                        ? Appearance.m3colors.m3onPrimary
                        : Appearance.colors.colOnLayer2
                }
            }
            }
        }
    }

    StyledText {
        id: label
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: actions.bottom
        anchors.topMargin: 8
        width: Math.min(implicitWidth, root.width)
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        font.pixelSize: Appearance.font.pixelSize.small
        readonly property bool warn: root.warning !== "" && (root.entries[root.selectedIndex].warn ?? false)
        color: warn ? Appearance.m3colors.m3error : Appearance.colors.colOnLayer1
        text: root.entries[root.selectedIndex].label + (warn ? "  ·  " + root.warning : "")
    }
}
