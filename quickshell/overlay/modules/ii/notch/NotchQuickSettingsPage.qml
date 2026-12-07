pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.models.quickToggles
import qs.modules.common.widgets
import qs.modules.ii.settings
import qs.modules.ii.sidebarRight

// archane: notch Quick settings. Uses the toggle list configured for pC's quick
// panel (Config.options.sidebar.quickToggles.android.toggles), rendered as pC
// dashboard toggle cards, plus pC's quick sliders.
Item {
    id: root

    required property Item pager
    property int staggerMs: 45

    readonly property int columns: 4
    readonly property var configured: (Config.options.sidebar.quickToggles.android.toggles ?? [])
        .filter(t => root.modelFor(t.type) !== null)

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

                    title: toggleModel.item?.name ?? ""
                    icon: toggleModel.item?.icon ?? "toggle_on"
                    override: ({
                        get: () => toggleModel.item?.toggled ?? false,
                        set: _ => toggleModel.item?.mainAction?.()
                    })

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
}
