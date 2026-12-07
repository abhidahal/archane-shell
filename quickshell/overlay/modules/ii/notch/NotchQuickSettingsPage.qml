pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.models.quickToggles
import qs.modules.common.widgets
import qs.modules.ii.settings
import qs.modules.ii.sidebarRight
import qs.modules.ii.sidebarRight.wifiNetworks
import qs.modules.ii.sidebarRight.bluetoothDevices
import qs.modules.ii.sidebarRight.volumeMixer
import qs.modules.ii.sidebarRight.nightLight
import qs.modules.ii.sidebarRight.vpn
import Quickshell.Bluetooth

// archane: notch Quick settings. Uses the toggle list configured for pC's quick
// panel (Config.options.sidebar.quickToggles.android.toggles), rendered as pC
// dashboard toggle cards, plus pC's quick sliders.
//
// Tiles with details (Wi-Fi, Bluetooth, output/input mixer, night light, VPN)
// get a detail button (also: right-click the tile). Details are pC's own
// sidebar dialogs, shown over this page; their "Details" button opens the
// full app (network settings, Bluetooth manager, pavucontrol).
Item {
    id: root

    required property Item pager
    property int staggerMs: 45

    // wifi, bluetooth, output, input, nightLight, vpn. Global so IPC/keybinds can
    // open one directly: qs -c archane ipc call notch detail wifi
    readonly property string detail: GlobalStates.notchDetail
    property string previousDetail: ""
    onDetailChanged: {
        if (previousDetail === "bluetooth" && Bluetooth.defaultAdapter)
            Bluetooth.defaultAdapter.discovering = false;
        if (detail === "wifi") {
            Network.enableWifi();
            Network.rescanWifi();
        } else if (detail === "bluetooth" && Bluetooth.defaultAdapter) {
            Bluetooth.defaultAdapter.enabled = true;
            Bluetooth.defaultAdapter.discovering = true;
        }
        previousDetail = detail;
    }
    Component.onCompleted: if (detail !== "") detailChanged()
    function detailFor(type) {
        switch (type) {
        case "network": return "wifi";
        case "bluetooth": return "bluetooth";
        case "audio": return "output";
        case "mic": return "input";
        case "nightLight": return "nightLight";
        case "vpn": return "vpn";
        case "powerProfile": return "powerProfile";
        case "shaders": return "shaders";
        case "compositorLayout": return "layout";
        default: return "";
        }
    }
    function openDetail(name) { GlobalStates.notchDetail = name; }
    function closeDetail() { GlobalStates.notchDetail = ""; }
    Component.onDestruction: if (root.detail === "bluetooth" && Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.discovering = false

    readonly property real dialogWidth: Math.max(320, Math.min(500, root.width - 40))
    // From the notch's final size, not root.height: the dialog fixes its height
    // when shown, which can be while the notch is still animating open.
    readonly property real dialogHeight: Math.max(240, Math.min(560, (root.QsWindow.window?.screen?.height ?? 1080) * 0.7 - 44))
    readonly property int columns: 6
    // Your configured quick toggles, plus these (always available here;
    // unavailable ones, e.g. WARP without warp-cli, hide themselves).
    readonly property var alwaysShown: ["notifications", "gameMode", "cloudflareWarp", "shaders", "compositorLayout", "docker", "powerProfile"]
    readonly property var configured: {
        const list = (Config.options.sidebar.quickToggles.android.toggles ?? [])
            .filter(t => root.modelFor(t.type) !== null);
        for (const type of root.alwaysShown)
            if (!list.some(t => t.type === type))
                list.push({ type: type, size: 1 });
        return list;
    }

    function modelFor(type) {
        switch (type) {
        case "network": return networkToggle;
        case "bluetooth": return bluetoothToggle;
        case "idleInhibitor": return idleInhibitorToggle;
        case "easyEffects": return easyEffectsToggle;
        case "nightLight": return nightLightToggle;
        case "darkMode": return darkModeToggle;
        case "cloudflareWarp": return cloudflareWarpToggle;
        case "gameMode": return gameModeToggle;
        case "screenSnip": return screenSnipToggle;
        case "colorPicker": return colorPickerToggle;
        case "onScreenKeyboard": return onScreenKeyboardToggle;
        case "mic": return micToggle;
        case "audio": return audioToggle;
        case "notifications": return notificationToggle;
        case "powerProfile": return powerProfilesToggle;
        case "musicRecognition": return musicRecognitionToggle;
        case "antiFlashbang": return antiFlashbangToggle;
        case "vpn": return vpnToggle;
        case "shaders": return shadersToggle;
        case "compositorLayout": return layoutToggle;
        case "docker": return dockerToggle;
        default: return null;
        }
    }

    Component { id: networkToggle; NetworkToggle {} }
    Component { id: bluetoothToggle; BluetoothToggle {} }
    Component { id: idleInhibitorToggle; IdleInhibitorToggle {} }
    Component { id: easyEffectsToggle; EasyEffectsToggle {} }
    Component { id: nightLightToggle; NightLightToggle {} }
    Component { id: darkModeToggle; DarkModeToggle {} }
    Component { id: cloudflareWarpToggle; CloudflareWarpToggle {} }
    Component { id: gameModeToggle; GameModeToggle {} }
    Component { id: screenSnipToggle; ScreenSnipToggle {} }
    Component { id: colorPickerToggle; ColorPickerToggle {} }
    Component { id: onScreenKeyboardToggle; OnScreenKeyboardToggle {} }
    Component { id: micToggle; MicToggle {} }
    Component { id: audioToggle; AudioToggle {} }
    Component { id: notificationToggle; NotificationToggle {} }
    Component { id: powerProfilesToggle; PowerProfilesToggle {} }
    Component { id: musicRecognitionToggle; MusicRecognitionToggle {} }
    Component { id: antiFlashbangToggle; AntiFlashbangToggle {} }
    Component { id: vpnToggle; VpnToggle {} }
    Component { id: shadersToggle; ShadersToggle {} }
    Component { id: layoutToggle; CompositorLayoutToggle {} }
    Component { id: dockerToggle; DockerToggle {} }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: root.columns
            rowSpacing: 12
            columnSpacing: 12

            Repeater {
                model: root.configured

                delegate: DashboardToggleCard {
                    id: tile
                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.columnSpan: Math.min(root.columns, Math.max(1, modelData.size ?? 1))
                    Layout.preferredWidth: Layout.columnSpan
                    Layout.minimumHeight: 96
                    visible: toggleModel.item?.available ?? false

                    pager: root.pager
                    staggerMs: root.staggerMs
                    animIndex: index
                    travelY: -60

                    // Power profile shows the current profile ("Performance") as its title
                    // Mode-style tiles show their current value as the title
                    title: ["powerProfile", "compositorLayout"].includes(modelData.type) ? (toggleModel.item?.statusText ?? "")
                        : modelData.type === "notifications" ? Translation.tr("Do not disturb")
                        : (toggleModel.item?.name ?? "")
                    statusOverride: modelData.type === "powerProfile" ? Translation.tr("Power profile")
                        : modelData.type === "compositorLayout" ? Translation.tr("Window layout")
                        : modelData.type === "docker" ? (toggleModel.item?.statusText ?? "")
                        : ""
                    // pC's notifications toggle is "on" when notifications are on;
                    // as a Do not disturb tile it's "on" while silenced.
                    readonly property bool inverted: modelData.type === "notifications"
                    icon: toggleModel.item?.icon ?? "toggle_on"
                    override: ({
                        get: () => tile.inverted ? !(toggleModel.item?.toggled ?? true) : (toggleModel.item?.toggled ?? false),
                        set: _ => {
                            if (tile.modelData.type === "docker") GlobalStates.notchOpen = false;
                            toggleModel.item?.mainAction?.();
                        }
                    })

                    readonly property string detailName: root.detailFor(modelData.type)
                    // Do not disturb's › opens the notification history
                    readonly property bool opensHistory: modelData.type === "notifications"
                    actionIcon: (detailName !== "" || opensHistory) ? "chevron_right" : ""
                    actionTip: Translation.tr("Details")
                    actionAlwaysVisible: true
                    onActionTriggered: tile.opensHistory ? GlobalStates.requestCenterNotifications("") : root.openDetail(tile.detailName)

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.RightButton
                        enabled: tile.detailName !== "" || tile.opensHistory
                        onClicked: tile.actionTriggered()
                    }

                    Loader {
                        id: toggleModel
                        sourceComponent: root.modelFor(tile.modelData.type)
                    }
                }
            }
        }

        DashboardCard {
            Layout.fillWidth: true
            Layout.preferredHeight: sliders.implicitHeight + 24
            pager: root.pager
            staggerMs: root.staggerMs
            animIndex: root.configured.length
            travelY: 60

            QuickSliders {
                id: sliders
                anchors.fill: parent
                anchors.margins: 12
                color: "transparent"
            }
        }
    }

    // Detail dialog over the page (pC's sidebar dialogs, sized for the notch)
    Loader {
        id: detailLoader
        anchors.fill: parent
        active: root.detail !== ""
        z: 10
        sourceComponent: {
            switch (root.detail) {
            case "wifi": return wifiDialog;
            case "bluetooth": return bluetoothDialog;
            case "output": return outputDialog;
            case "input": return inputDialog;
            case "nightLight": return nightLightDialog;
            case "vpn": return vpnDialog;
            case "powerProfile": return powerProfileDialog;
            case "shaders": return shaderDialog;
            case "layout": return layoutDialog;
            default: return null;
            }
        }
        // Show one tick later: the dialog fixes its height when shown, and the
        // page may still be laying out right after a tab switch.
        onLoaded: Qt.callLater(() => {
            if (!detailLoader.item) return;
            detailLoader.item.show = true;
            detailLoader.item.forceActiveFocus();
        })
        Connections {
            target: detailLoader.item
            function onDismiss() { root.closeDetail() }
        }
    }
    Component { id: wifiDialog; WifiDialog { backgroundWidth: root.dialogWidth; backgroundHeight: root.dialogHeight } }
    Component { id: bluetoothDialog; BluetoothDialog { backgroundWidth: root.dialogWidth; backgroundHeight: root.dialogHeight } }
    Component { id: outputDialog; VolumeDialog { isSink: true; backgroundWidth: root.dialogWidth; backgroundHeight: root.dialogHeight } }
    Component { id: inputDialog; VolumeDialog { isSink: false; backgroundWidth: root.dialogWidth; backgroundHeight: root.dialogHeight } }
    // pC sizes this one 700px; the notch grows for it (CenterNotchNotifications.tallDetail)
    Component { id: nightLightDialog; NightLightDialog { backgroundWidth: root.dialogWidth; backgroundHeight: Math.min(700, Math.min(780, (root.QsWindow.window?.screen?.height ?? 1080) * 0.85) - 44) } }
    Component { id: vpnDialog; VpnDialog { backgroundWidth: root.dialogWidth } }
    Component { id: powerProfileDialog; PowerProfileDialog { backgroundWidth: root.dialogWidth } }
    Component { id: shaderDialog; ShaderDialog { backgroundWidth: root.dialogWidth; backgroundHeight: root.dialogHeight } }
    Component { id: layoutDialog; LayoutDialog { backgroundWidth: root.dialogWidth } }
}
