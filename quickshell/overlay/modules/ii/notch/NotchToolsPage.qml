pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.models.quickToggles
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight.pomodoro

// archane: notch Tools. Quick screen/desktop tools, the converter (dev tools),
// and pC's pomodoro / timer / stopwatch - as end4-pC dashboard cards.
Item {
    id: root

    required property Item pager
    property int staggerMs: 45

    // Screen tools must not capture the notch itself: close it, then fire the
    // tool's existing quickshell global shortcut once the notch has animated away.
    function runGlobal(name) {
        GlobalStates.notchOpen = false;
        Quickshell.execDetached(["bash", "-c", `sleep 0.4; hyprctl dispatch 'hl.dsp.global("quickshell:${name}")'`]);
    }
    function runModel(model) {
        GlobalStates.notchOpen = false;
        delayed.action = () => model.mainAction();
        delayed.restart();
    }
    Timer {
        id: delayed
        property var action: null
        interval: 400
        onTriggered: action?.()
    }

    ColorPickerToggle { id: colorPicker }
    MusicRecognitionToggle { id: musicRecognition }
    OnScreenKeyboardToggle { id: osk }

    readonly property var tools: [
        { name: Translation.tr("Screenshot"), icon: "screenshot_region", run: () => root.runGlobal("regionScreenshot") },
        { name: Translation.tr("Record"), icon: "screen_record", run: () => root.runGlobal("regionRecord") },
        { name: Translation.tr("Text (OCR)"), icon: "document_scanner", run: () => root.runGlobal("regionOcr") },
        { name: Translation.tr("Lens"), icon: "image_search", run: () => root.runGlobal("regionSearch") },
        { name: Translation.tr("Translate"), icon: "translate", run: () => root.runGlobal("screenTranslate") },
        { name: Translation.tr("Color picker"), icon: "colorize", run: () => root.runModel(colorPicker) },
        { name: Translation.tr("Clipboard"), icon: "content_paste", run: () => root.runGlobal("overviewClipboardToggle") },
        { name: Translation.tr("Emoji"), icon: "mood", run: () => root.runGlobal("overviewEmojiToggle") },
        { name: Translation.tr("Identify song"), icon: "music_cast", run: () => root.runModel(musicRecognition) },
        { name: Translation.tr("Keyboard"), icon: "keyboard", run: () => osk.mainAction() },
    ]

    RowLayout {
        anchors.fill: parent
        spacing: 12

        // ── Quick tools ─────────────────────────────────────────────────
        GridLayout {
            Layout.fillHeight: true
            Layout.preferredWidth: 300
            Layout.maximumWidth: 300
            columns: 2
            rowSpacing: 10
            columnSpacing: 10

            Repeater {
                model: root.tools

                delegate: DashboardCard {
                    id: tool
                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    pager: root.pager
                    staggerMs: root.staggerMs
                    animIndex: index
                    travelX: -200
                    tint: hover.hovered ? Appearance.colors.colLayer1Hover : Appearance.colors.colLayer1
                    Behavior on tint { ColorAnimation { duration: 150 } }

                    HoverHandler { id: hover }

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 12
                        spacing: 6
                        MaterialShapeWrappedMaterialSymbol {
                            Layout.alignment: Qt.AlignHCenter
                            shape: MaterialShape.Shape.Cookie6Sided
                            text: tool.modelData.icon
                            iconSize: 20
                            fill: 1
                            padding: 8
                            color: Appearance.colors.colSecondaryContainer
                            colSymbol: Appearance.colors.colOnSecondaryContainer
                        }
                        StyledText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: tool.modelData.name
                            font.pixelSize: Appearance.font.pixelSize.small
                            font.weight: Font.DemiBold
                            color: Appearance.colors.colOnLayer1
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: tool.modelData.run()
                    }
                }
            }
        }

        // ── Converter / dev tools ───────────────────────────────────────
        NotchConverterCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            pager: root.pager
            staggerMs: root.staggerMs
            animIndex: root.tools.length
            travelY: 60
        }

        // ── Timer ───────────────────────────────────────────────────────
        DashboardCard {
            Layout.fillHeight: true
            Layout.preferredWidth: 340 // fits Pomodoro / Stopwatch / Countdown tabs
            pager: root.pager
            staggerMs: root.staggerMs
            animIndex: root.tools.length + 1
            travelX: 300
            clip: true

            PomodoroWidget {
                anchors.fill: parent
                anchors.margins: 8
            }
        }
    }
}
