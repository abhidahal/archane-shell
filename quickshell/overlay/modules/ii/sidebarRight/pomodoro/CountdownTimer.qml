import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts

// archane: Countdown tab for the timer widget (notch Tools page), next to
// Pomodoro and Stopwatch. TimerService already had a countdown (used by the
// dynamic island and the desktop timer widget) but no place to set one.
// Add time with the chips (works while running too), Start/Pause, Reset.
// A notification fires when it reaches zero.
Item {
    id: countdownTab
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property int secondsLeft: TimerService.countdownSecondsLeft
    readonly property int total: TimerService.countdownDuration
    readonly property bool running: TimerService.countdownRunning
    readonly property bool hasTime: total > 0

    function format(s) {
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60).toString().padStart(2, "0");
        const sec = Math.floor(s % 60).toString().padStart(2, "0");
        return h > 0 ? `${h}:${m}:${sec}` : `${m}:${sec}`;
    }

    ColumnLayout {
        anchors {
            fill: parent
            topMargin: 8
            leftMargin: 16
            rightMargin: 16
            bottomMargin: 6
        }
        spacing: 12

        Item { Layout.fillHeight: true }

        // Time left
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            font.pixelSize: 40
            font.features: { "tnum": 1 }
            color: countdownTab.hasTime ? Appearance.m3colors.m3onSurface : Appearance.colors.colSubtext
            text: countdownTab.format(countdownTab.secondsLeft)
        }

        // Progress
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            implicitHeight: 6
            radius: 3
            color: Appearance.colors.colLayer2
            Rectangle {
                height: parent.height
                radius: parent.radius
                width: countdownTab.total > 0 ? parent.width * Math.max(0, Math.min(1, countdownTab.secondsLeft / countdownTab.total)) : 0
                color: Appearance.colors.colPrimary
                Behavior on width { NumberAnimation { duration: 300 } }
            }
        }

        // Quick add
        Flow {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            spacing: 6
            Repeater {
                model: [1, 5, 10, 15, 30, 60]
                delegate: RippleButton {
                    required property int modelData
                    implicitHeight: 30
                    implicitWidth: 52
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.colors.colSecondaryContainer
                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                    colRipple: Appearance.colors.colSecondaryContainerActive
                    onClicked: TimerService.addCountdownMinutes(modelData)
                    contentItem: StyledText {
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colOnSecondaryContainer
                        text: modelData >= 60 ? `+${modelData / 60}h` : `+${modelData}m`
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        // Controls (same look as the stopwatch's)
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 4

            RippleButton {
                Layout.preferredHeight: 35
                Layout.preferredWidth: 90
                font.pixelSize: Appearance.font.pixelSize.larger
                enabled: countdownTab.hasTime
                onClicked: TimerService.toggleCountdown()
                colBackground: countdownTab.running ? Appearance.colors.colSecondaryContainer : Appearance.colors.colPrimary
                colBackgroundHover: countdownTab.running ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colPrimaryHover
                colRipple: countdownTab.running ? Appearance.colors.colSecondaryContainerActive : Appearance.colors.colPrimaryActive
                contentItem: StyledText {
                    horizontalAlignment: Text.AlignHCenter
                    color: countdownTab.running ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnPrimary
                    text: countdownTab.running ? Translation.tr("Pause")
                        : countdownTab.secondsLeft < countdownTab.total ? Translation.tr("Resume") : Translation.tr("Start")
                }
            }

            RippleButton {
                Layout.preferredHeight: 35
                Layout.preferredWidth: 90
                font.pixelSize: Appearance.font.pixelSize.larger
                enabled: countdownTab.hasTime
                onClicked: TimerService.resetCountdown()
                colBackground: Appearance.colors.colErrorContainer
                colBackgroundHover: Appearance.colors.colErrorContainerHover
                colRipple: Appearance.colors.colErrorContainerActive
                contentItem: StyledText {
                    horizontalAlignment: Text.AlignHCenter
                    color: Appearance.colors.colOnErrorContainer
                    text: Translation.tr("Reset")
                }
            }
        }
    }
}
