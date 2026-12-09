import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// archane: a running (or paused, unfinished) timer in its own little island,
// placed outside the dynamic island by DynamicIsland so it never pushes the
// clock off center. Click pauses/resumes; right-click opens the notch Tools tab
// (where the Pomodoro / Stopwatch / Countdown card lives).
Revealer {
    id: box
    property string kind: "pomodoro" // "pomodoro" | "countdown" | "stopwatch"
    property color surface: Appearance.colors.colUiBackground
    property real boxHeight: 32

    readonly property bool running: kind === "pomodoro" ? TimerService.pomodoroRunning
        : kind === "countdown" ? TimerService.countdownRunning
        : TimerService.stopwatchRunning
    readonly property bool active: kind === "pomodoro"
            ? (TimerService.pomodoroRunning || TimerService.pomodoroSecondsLeft < TimerService.pomodoroLapDuration)
        : kind === "countdown" ? TimerService.countdownDuration > 0
        : (TimerService.stopwatchRunning || TimerService.stopwatchTime > 0)
    readonly property string icon: kind === "pomodoro" ? (TimerService.pomodoroBreak ? "coffee" : "search_activity")
        : kind === "countdown" ? "hourglass_top" : "timer"
    readonly property string value: kind === "pomodoro" ? TimerService.formatSeconds(TimerService.pomodoroSecondsLeft)
        : kind === "countdown" ? TimerService.formatSeconds(TimerService.countdownSecondsLeft)
        : TimerService.formatSeconds(Math.floor(TimerService.stopwatchTime / 100))
    readonly property color accent: kind === "pomodoro" && TimerService.pomodoroBreak ? Appearance.colors.colTertiary
        : kind === "countdown" ? Appearance.colors.colSecondary : Appearance.colors.colPrimary

    function toggle() {
        if (kind === "pomodoro") TimerService.togglePomodoro();
        else if (kind === "countdown") TimerService.toggleCountdown();
        else TimerService.toggleStopwatch();
    }

    reveal: active

    Rectangle {
        implicitWidth: boxRow.implicitWidth + 22
        implicitHeight: box.boxHeight
        radius: height / 2
        color: box.surface
        border.width: 1
        border.color: Appearance.colors.colLayer0Border

        RowLayout {
            id: boxRow
            anchors.centerIn: parent
            spacing: 4
            opacity: box.running ? 1 : 0.6
            Behavior on opacity { NumberAnimation { duration: 180 } }
            MaterialSymbol {
                text: box.running ? box.icon : "pause"
                iconSize: Appearance.font.pixelSize.normal
                fill: 1
                color: box.accent
            }
            StyledText {
                text: box.value
                font.pixelSize: Appearance.font.pixelSize.small
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
                color: Appearance.colors.colOnLayer0
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: event => {
                if (event.button === Qt.RightButton) GlobalStates.openNotch("tools");
                else box.toggle();
            }
        }
    }
}
