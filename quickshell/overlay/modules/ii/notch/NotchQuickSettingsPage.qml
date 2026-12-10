pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight

// archane: notch Quick settings. The toggle list configured for pC's quick
// panel (Config.options.sidebar.quickToggles.android.toggles) plus a few
// always-shown ones, as pC dashboard toggle cards (NotchToggleTile), and pC's
// quick sliders. Detail panels open via NotchDetailHost (in NotchDashboard).
// Docker, Keep awake, Window layout and Power profile live on the Home tab;
// audio output/input on the Media tab (mixer cards).
Item {
    id: root

    required property Item pager
    property int staggerMs: 45

    readonly property int columns: 6
    readonly property var knownTypes: ["network", "bluetooth", "idleInhibitor", "easyEffects", "nightLight", "darkMode",
        "cloudflareWarp", "gameMode", "screenSnip", "colorPicker", "onScreenKeyboard", "mic", "audio",
        "notifications", "powerProfile", "musicRecognition", "antiFlashbang", "vpn", "shaders",
        "compositorLayout", "docker", "hyprglass"]
    // Shown on other tabs instead: Home (system tiles) and Media (audio mixers)
    readonly property var elsewhere: ["docker", "idleInhibitor", "compositorLayout", "powerProfile", "audio", "mic"]
    // Always shown here; unavailable ones (e.g. WARP without warp-cli) hide themselves
    readonly property var alwaysShown: ["notifications", "gameMode", "cloudflareWarp", "shaders", "hyprglass"]
    readonly property var configured: {
        const list = (Config.options.sidebar.quickToggles.android.toggles ?? [])
            .filter(t => root.knownTypes.includes(t.type) && !root.elsewhere.includes(t.type));
        for (const type of root.alwaysShown)
            if (!list.some(t => t.type === type))
                list.push({ type: type, size: 1 });
        return list;
    }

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

                delegate: NotchToggleTile {
                    required property var modelData
                    required property int index
                    type: modelData.type

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.columnSpan: Math.min(root.columns, Math.max(1, modelData.size ?? 1))
                    Layout.preferredWidth: Layout.columnSpan
                    Layout.minimumHeight: 96

                    pager: root.pager
                    staggerMs: root.staggerMs
                    animIndex: index
                    travelY: -60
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
