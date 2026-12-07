pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs
import qs.services
import qs.modules.ii.sidebarRight.wifiNetworks
import qs.modules.ii.sidebarRight.bluetoothDevices
import qs.modules.ii.sidebarRight.volumeMixer
import qs.modules.ii.sidebarRight.nightLight
import qs.modules.ii.sidebarRight.vpn

// archane: shows the open detail panel (GlobalStates.notchDetail) over the
// notch's current page, whichever tab opened it. Panels are pC's sidebar
// dialogs (their "Details" button opens the full app) plus archane's power
// profile, window layout and shader pickers.
Item {
    id: root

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
    Component.onDestruction: if (previousDetail === "bluetooth" && Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.discovering = false

    readonly property real screenHeight: root.QsWindow.window?.screen?.height ?? 1080
    readonly property real dialogWidth: Math.max(320, Math.min(500, root.width - 40))
    // From the notch's final size, not root.height: a dialog fixes its height
    // when shown, which can be while the notch is still animating open.
    readonly property real dialogHeight: Math.max(240, Math.min(560, screenHeight * 0.7 - 44))

    Loader {
        id: detailLoader
        anchors.fill: parent
        active: root.detail !== ""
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
        // Show one tick later: the page may still be laying out after a tab switch.
        onLoaded: Qt.callLater(() => {
            if (!detailLoader.item) return;
            detailLoader.item.show = true;
            detailLoader.item.forceActiveFocus();
        })
        Connections {
            target: detailLoader.item
            function onDismiss() { GlobalStates.notchDetail = "" }
        }
    }

    Component { id: wifiDialog; WifiDialog { backgroundWidth: root.dialogWidth; backgroundHeight: root.dialogHeight } }
    Component { id: bluetoothDialog; BluetoothDialog { backgroundWidth: root.dialogWidth; backgroundHeight: root.dialogHeight } }
    Component { id: outputDialog; VolumeDialog { isSink: true; backgroundWidth: root.dialogWidth; backgroundHeight: root.dialogHeight } }
    Component { id: inputDialog; VolumeDialog { isSink: false; backgroundWidth: root.dialogWidth; backgroundHeight: root.dialogHeight } }
    // pC sizes this one 700px; the notch grows for it (CenterNotchNotifications.tallDetail)
    Component { id: nightLightDialog; NightLightDialog { backgroundWidth: root.dialogWidth; backgroundHeight: Math.min(700, Math.min(780, root.screenHeight * 0.85) - 44) } }
    Component { id: vpnDialog; VpnDialog { backgroundWidth: root.dialogWidth } }
    Component { id: powerProfileDialog; PowerProfileDialog { backgroundWidth: root.dialogWidth } }
    Component { id: shaderDialog; ShaderDialog { backgroundWidth: root.dialogWidth; backgroundHeight: root.dialogHeight } }
    Component { id: layoutDialog; LayoutDialog { backgroundWidth: root.dialogWidth } }
}
