pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.models.quickToggles

// archane: the dynamic island at rest. Shows the time (Settings > time format)
// and nothing else by default. Indicators appear only while something is
// active: music left of the time, changed modes right of it (power profile
// lives in the notch's Quick settings, not here). Hover the island
// to peek at the playing track; click to open the notch.
Item {
    id: diClockRoot
    required property Item di
    anchors.fill: parent

    readonly property real sidePadding: 14
    readonly property color fg: Appearance.colors.colOnLayer0
    readonly property int iconSize: Appearance.font.pixelSize.normal
    readonly property bool systemIconsElsewhere:
        Config.options.bar.layouts.leftLayout.includes("systemIcons")
        || Config.options.bar.layouts.rightLayout.includes("systemIcons")
    // Same rule as pC's idle island: if the clock sits beside the island, don't repeat it.
    readonly property bool clockBesideIsland: Config.options.bar.dynamicIsland.leftWidget === "clockWidget"
        || Config.options.bar.dynamicIsland.rightWidget === "clockWidget"
    readonly property bool musicPlaying: diClockRoot.di.activePlayer?.isPlaying ?? false

    GameModeToggle { id: gameMode }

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

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        onImplicitWidthChanged: diClockRoot.di.idleTextContentWidth = row.implicitWidth + diClockRoot.sidePadding * 2
        Component.onCompleted: diClockRoot.di.idleTextContentWidth = row.implicitWidth + diClockRoot.sidePadding * 2

        // ── Left: music ─────────────────────────────────────────────────
        Revealer {
            reveal: diClockRoot.di.hasMedia
            MaterialSymbol {
                text: diClockRoot.musicPlaying ? "graphic_eq" : "music_note"
                iconSize: diClockRoot.iconSize
                fill: 1
                color: Appearance.colors.colPrimary
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: GlobalStates.notchEnabled
                        ? GlobalStates.toggleNotch("media")
                        : (diClockRoot.di.activePlayer?.togglePlaying())
                }
            }
        }

        // ── Center: time ────────────────────────────────────────────────
        StyledText {
            Layout.alignment: Qt.AlignVCenter
            text: diClockRoot.clockBesideIsland ? (Weather.data?.temp ?? "") : DateTime.time
            font.pixelSize: diClockRoot.di.isMaterial ? Appearance.font.pixelSize.normal : Appearance.font.pixelSize.small
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            color: diClockRoot.fg
        }

        // ── Right: modes, only while active ─────────────────────────────
        Indicator {
            reveal: !diClockRoot.systemIconsElsewhere && (Audio.sink?.audio?.muted ?? false)
            icon: "volume_off"
        }
        Indicator {
            reveal: !diClockRoot.systemIconsElsewhere && (Audio.source?.audio?.muted ?? false)
            icon: "mic_off"
        }
        Indicator {
            reveal: Idle.inhibit
            icon: "coffee"
        }
        Indicator {
            reveal: Hyprsunset.temperatureActive
            icon: "bedtime"
        }
        Indicator {
            reveal: gameMode.toggled
            icon: "gamepad"
        }
        Indicator {
            reveal: HyprlandAntiFlashbangShader.enabled
            icon: "flash_off"
        }
        Indicator {
            // any other screen shader (Quick settings > Shaders)
            reveal: HyprlandAntiFlashbangShader.shaderActive && !HyprlandAntiFlashbangShader.enabled
            icon: "auto_fix_high"
        }
        Indicator {
            reveal: Vpn.connected
            icon: "vpn_lock"
        }
        // Running containers (also keeps the Docker service - and its
        // Ctrl+Super+D picker shortcut - alive)
        Revealer {
            reveal: Docker.runningCount > 0
            RowLayout {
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
        }
        Indicator {
            reveal: !diClockRoot.systemIconsElsewhere && !Network.ethernet
                && (Network.wifiStatus === "disconnected" || Network.wifiStatus === "disabled")
            icon: "wifi_off"
            tint: Appearance.colors.colError
        }

        // Notifications: unread count, or the paused bell in Do Not Disturb.
        // Always opens the notification history (including in DND).
        Revealer {
            reveal: diClockRoot.di.notchNotificationsEnabled && ((Notifications.unread ?? 0) > 0 || Notifications.silent)
            Item {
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
        }
    }
}
