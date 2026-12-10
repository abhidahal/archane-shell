pragma ComponentBehavior: Bound
import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.common.models.quickToggles
import qs.modules.ii.settings

// archane: one quick toggle as an end4-pC dashboard toggle card, used by the
// notch's Quick settings and Home tabs. `type` is a pC quick-toggle id
// (network, bluetooth, idleInhibitor, …) or an archane one (shaders,
// compositorLayout, docker, hyprglass). › / right-click opens its detail panel
// (GlobalStates.notchDetail, shown by NotchDetailHost).
DashboardToggleCard {
    id: tile

    required property string type
    readonly property var model: toggleModel.item
    visible: model?.available ?? false

    // Mode-style tiles show their current value as the title
    title: ["powerProfile", "compositorLayout"].includes(type) ? (model?.statusText ?? "")
        : type === "notifications" ? Translation.tr("Do not disturb")
        : type === "idleInhibitor" ? Translation.tr("Keep awake")
        : (model?.name ?? "")
    statusOverride: type === "powerProfile" ? Translation.tr("Power profile")
        : type === "compositorLayout" ? Translation.tr("Window layout")
        : type === "docker" ? (model?.statusText ?? "")
        : ""
    icon: model?.icon ?? "toggle_on"

    // pC's notifications toggle is "on" when notifications are on; as a Do not
    // disturb tile it's "on" while silenced.
    readonly property bool inverted: type === "notifications"
    override: ({
        get: () => tile.inverted ? !(tile.model?.toggled ?? true) : (tile.model?.toggled ?? false),
        set: _ => {
            if (tile.type === "docker") GlobalStates.notchOpen = false; // picker opens outside the notch
            tile.model?.mainAction?.();
        }
    })

    readonly property string detailName: {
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
    // Do not disturb's › opens the notification history
    readonly property bool opensHistory: type === "notifications"
    actionIcon: (detailName !== "" || opensHistory) ? "chevron_right" : ""
    actionTip: Translation.tr("Details")
    actionAlwaysVisible: true
    onActionTriggered: opensHistory ? GlobalStates.requestCenterNotifications("") : (GlobalStates.notchDetail = detailName)

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        enabled: tile.detailName !== "" || tile.opensHistory
        onClicked: tile.actionTriggered()
    }

    Loader {
        id: toggleModel
        sourceComponent: {
            switch (tile.type) {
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
            case "hyprglass": return hyprglassToggle;
            default: return null;
            }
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
    Component { id: hyprglassToggle; HyprglassToggle {} }

}
