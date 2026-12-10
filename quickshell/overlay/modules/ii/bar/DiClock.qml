pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.models.quickToggles

// archane: the dynamic island at rest. Shows the time (Settings > time format)
// and nothing else by default. Indicators appear only while something is active.
//
// The island always wraps its content exactly - no empty padding. To keep the
// time centered, active indicators are shared out between the two sides so both
// are about equally wide (music always starts the left side, notifications
// always end the right; everything in between goes to whichever side is
// lighter). With an odd one out the time simply sits slightly off center.
//
// Pomodoro / countdown / stopwatch are not in here: they sit in their own boxes
// outside the island (DiTimerBox, placed by DynamicIsland).
// Hover the island to peek at the playing track; click to open the notch.
Item {
    id: diClockRoot
    required property Item di
    anchors.fill: parent

    readonly property real sidePadding: 14
    readonly property real gap: 6
    readonly property color fg: Appearance.colors.colOnLayer0
    readonly property int iconSize: Appearance.font.pixelSize.normal
    readonly property bool systemIconsElsewhere:
        Config.options.bar.layouts.leftLayout.includes("systemIcons")
        || Config.options.bar.layouts.rightLayout.includes("systemIcons")
    // Same rule as pC's idle island: if the clock sits beside the island, don't repeat it.
    readonly property bool clockBesideIsland: Config.options.bar.dynamicIsland.leftWidget === "clockWidget"
        || Config.options.bar.dynamicIsland.rightWidget === "clockWidget"
    readonly property bool musicPlaying: diClockRoot.di.activePlayer?.isPlaying ?? false
    readonly property string musicStyle: Config.options.bar.dynamicIsland.visualizerStyle ?? "dots"
    // Starts the HyprGlass service at shell start (QML singletons load lazily),
    // so the glass tint follows the theme without opening Quick settings first.
    readonly property bool glassLoaded: HyprGlass.available
    // Same for alarms: they must fire even if the timer widget was never opened.
    readonly property int alarmCount: AlarmService.alarms.length
    // And calendar sync (Google Calendar), so it syncs and notifies in the background.
    readonly property bool calendarLoaded: CalendarEvents.usingGoogle

    GameModeToggle { id: gameMode }

    // ── What's active, in left-to-right preference order ────────────────
    // w is an estimate used only to balance the sides.
    function countWidth(n) { return n > 0 ? 2 + 7 * String(n).length : 0; }
    readonly property var items: {
        const i = diClockRoot.iconSize;
        const unread = Notifications.unread ?? 0;
        return [
            { id: "music",   on: diClockRoot.di.hasMedia,
              w: diClockRoot.musicPlaying && diClockRoot.musicStyle !== "none" ? (diClockRoot.musicStyle === "wave" ? 34 : 25) : i },
            { id: "docker",  on: Docker.runningCount > 0, w: i + diClockRoot.countWidth(Docker.runningCount) },
            { id: "vpn",     on: Vpn.connected, w: i },
            { id: "wifiOff", on: !diClockRoot.systemIconsElsewhere && !Network.ethernet
                                 && (Network.wifiStatus === "disconnected" || Network.wifiStatus === "disabled"), w: i },
            { id: "muted",   on: !diClockRoot.systemIconsElsewhere && (Audio.sink?.audio?.muted ?? false), w: i },
            { id: "micOff",  on: !diClockRoot.systemIconsElsewhere && (Audio.source?.audio?.muted ?? false), w: i },
            { id: "awake",   on: Idle.inhibit, w: i },
            // Also loads the KeyboardClick service, which owns the Super+K shortcut.
            { id: "clicks",  on: KeyboardClick.enabled, w: i },
            { id: "night",   on: Hyprsunset.temperatureActive, w: i },
            { id: "game",    on: gameMode.toggled, w: i },
            { id: "flash",   on: HyprlandAntiFlashbangShader.enabled, w: i },
            { id: "shader",  on: HyprlandAntiFlashbangShader.shaderActive && !HyprlandAntiFlashbangShader.enabled, w: i },
            { id: "notif",   on: diClockRoot.di.notchNotificationsEnabled && (unread > 0 || Notifications.silent),
              w: i + diClockRoot.countWidth(unread) },
        ];
    }
    // id -> "left" | "right": fill the left side up to half the total width.
    readonly property var sideOf: {
        const active = diClockRoot.items.filter(it => it.on);
        const total = active.reduce((sum, it) => sum + it.w + diClockRoot.gap, 0);
        let acc = 0;
        const out = {};
        for (const it of active) {
            const w = it.w + diClockRoot.gap;
            if (acc + w / 2 <= total / 2) { out[it.id] = "left"; acc += w; }
            else out[it.id] = "right";
        }
        return out;
    }
    function shown(id, side) { return diClockRoot.sideOf[id] === side; }

    // ── Island width: exactly the content ───────────────────────────────
    readonly property real contentWidth: row.implicitWidth
    onContentWidthChanged: diClockRoot.di.idleTextContentWidth = contentWidth + sidePadding * 2
    Component.onCompleted: diClockRoot.di.idleTextContentWidth = contentWidth + sidePadding * 2

    // ── Indicator views (each placed on whichever side sideOf says) ─────
    component Indicator: Revealer {
        id: indicator
        property string icon: ""
        property color tint: diClockRoot.fg
        MaterialSymbol {
            text: indicator.icon
            iconSize: diClockRoot.iconSize
            fill: 1
            color: indicator.tint
        }
    }

    // Live audio visualizer while playing (Settings > Bar > Dynamic island >
    // visualizer style: dots / wave), a note icon while paused.
    // Click: notch Media tab · middle-click: play/pause · scroll: next/previous.
    component MusicView: Item {
        id: music
        readonly property bool live: diClockRoot.musicPlaying && diClockRoot.musicStyle !== "none"
        implicitWidth: live ? (diClockRoot.musicStyle === "wave" ? 34 : dots.implicitWidth) : noteIcon.implicitWidth
        implicitHeight: diClockRoot.iconSize + 4
        Behavior on implicitWidth { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        MaterialSymbol {
            id: noteIcon
            anchors.centerIn: parent
            visible: !music.live
            text: "music_note"
            iconSize: diClockRoot.iconSize
            fill: 1
            color: Appearance.colors.colPrimary
        }
        Visualizer {
            id: dots
            anchors.centerIn: parent
            visible: music.live && diClockRoot.musicStyle !== "wave"
            height: diClockRoot.di.pillHeight * 0.6
            vertical: false
            isMaterial: false
            barCount: 5
            dotSize: 3
            dotSpacing: 2
            maxBarHeight: diClockRoot.di.pillHeight * 0.6
            barColor: Appearance.colors.colPrimary
        }
        WaveVisualizer {
            anchors.centerIn: parent
            visible: music.live && diClockRoot.musicStyle === "wave"
            width: 34
            height: diClockRoot.di.pillHeight * 0.7
            live: diClockRoot.musicPlaying
            points: GlobalStates.visualizerPoints
            maxVisualizerValue: 1000
            smoothing: 2
            color: Appearance.colors.colPrimary
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: event => {
                const player = diClockRoot.di.activePlayer;
                if (event.button === Qt.MiddleButton) player?.togglePlaying();
                else if (GlobalStates.notchEnabled) GlobalStates.toggleNotch("media");
                else player?.togglePlaying();
            }
            onWheel: wheel => {
                const player = diClockRoot.di.activePlayer;
                if (!player) return;
                if (wheel.angleDelta.y > 0 && player.canGoNext) player.next();
                else if (wheel.angleDelta.y < 0 && player.canGoPrevious) player.previous();
            }
        }
    }

    // Docker / Podman: only while containers run, with the running count.
    // Click opens the container picker (same as Ctrl+Super+D).
    component DockerView: Item {
        implicitWidth: dockerRow.implicitWidth
        implicitHeight: dockerRow.implicitHeight
        RowLayout {
            id: dockerRow
            spacing: 2
            MaterialSymbol {
                text: "deployed_code"
                iconSize: diClockRoot.iconSize
                fill: 1
                color: diClockRoot.fg
            }
            StyledText {
                text: `${Docker.runningCount}`
                font.pixelSize: Appearance.font.pixelSize.smallest
                font.features: { "tnum": 1 }
                color: diClockRoot.fg
            }
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: Docker.openPicker()
        }
    }

    // Notifications: unread count, or the paused bell in Do Not Disturb.
    // Always opens the notification history (including in DND).
    component NotifView: Item {
        implicitWidth: notifRow.implicitWidth
        implicitHeight: notifRow.implicitHeight
        RowLayout {
            id: notifRow
            spacing: 2
            MaterialSymbol {
                text: Notifications.silent ? "notifications_paused" : "notifications"
                iconSize: diClockRoot.iconSize
                fill: 1
                color: diClockRoot.fg
            }
            StyledText {
                visible: (Notifications.unread ?? 0) > 0
                text: `${Notifications.unread}`
                font.pixelSize: Appearance.font.pixelSize.smallest
                font.features: { "tnum": 1 }
                color: diClockRoot.fg
            }
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: diClockRoot.di.openNotificationHistory()
        }
    }

    // One side's worth of indicators, in preference order.
    component SideRow: RowLayout {
        id: sideRow
        required property string side
        spacing: diClockRoot.gap

        Revealer { reveal: diClockRoot.shown("music", sideRow.side); MusicView {} }
        Revealer { reveal: diClockRoot.shown("docker", sideRow.side); DockerView {} }
        Indicator { reveal: diClockRoot.shown("vpn", sideRow.side); icon: "vpn_lock" }
        Indicator { reveal: diClockRoot.shown("wifiOff", sideRow.side); icon: "wifi_off"; tint: Appearance.colors.colError }
        Indicator { reveal: diClockRoot.shown("muted", sideRow.side); icon: "volume_off" }
        Indicator { reveal: diClockRoot.shown("micOff", sideRow.side); icon: "mic_off" }
        Indicator { reveal: diClockRoot.shown("awake", sideRow.side); icon: "coffee" }
        Indicator { reveal: diClockRoot.shown("clicks", sideRow.side); icon: "keyboard" }
        Indicator { reveal: diClockRoot.shown("night", sideRow.side); icon: "bedtime" }
        Indicator { reveal: diClockRoot.shown("game", sideRow.side); icon: "gamepad" }
        Indicator { reveal: diClockRoot.shown("flash", sideRow.side); icon: "flash_off" }
        Indicator { reveal: diClockRoot.shown("shader", sideRow.side); icon: "auto_fix_high" } // any other screen shader
        Revealer { reveal: diClockRoot.shown("notif", sideRow.side); NotifView {} }
    }

    // ── Layout: [left] time [right], wrapped tightly ────────────────────
    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: diClockRoot.gap
        SideRow {
            id: leftRow
            side: "left"
            visible: implicitWidth > 0
        }
        StyledText {
            id: timeText
            Layout.alignment: Qt.AlignVCenter
            text: diClockRoot.clockBesideIsland ? (Weather.data?.temp ?? "") : DateTime.time
            font.pixelSize: diClockRoot.di.isMaterial ? Appearance.font.pixelSize.normal : Appearance.font.pixelSize.small
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            color: diClockRoot.fg
        }
        SideRow {
            id: rightRow
            side: "right"
            visible: implicitWidth > 0
        }
    }
}
