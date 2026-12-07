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

// archane: notch Tools. Screen tools as pC-dashboard action cards, plus pC's
// pomodoro / timer / stopwatch widget.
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
        { name: Translation.tr("Screenshot"), sub: Translation.tr("Region to clipboard"), icon: "screenshot_region", run: () => root.runGlobal("regionScreenshot") },
        { name: Translation.tr("Record"), sub: Translation.tr("Region recording"), icon: "screen_record", run: () => root.runGlobal("regionRecord") },
        { name: Translation.tr("Text (OCR)"), sub: Translation.tr("Copy text from screen"), icon: "document_scanner", run: () => root.runGlobal("regionOcr") },
        { name: Translation.tr("Lens"), sub: Translation.tr("Search a region"), icon: "image_search", run: () => root.runGlobal("regionSearch") },
        { name: Translation.tr("Translate"), sub: Translation.tr("Translate the screen"), icon: "translate", run: () => root.runGlobal("screenTranslate") },
        { name: Translation.tr("Color picker"), sub: Translation.tr("Pick a pixel"), icon: "colorize", run: () => root.runModel(colorPicker) },
        { name: Translation.tr("Identify song"), sub: Translation.tr("Music recognition"), icon: "music_cast", run: () => root.runModel(musicRecognition) },
        { name: Translation.tr("Keyboard"), sub: Translation.tr("On-screen keyboard"), icon: "keyboard", run: () => { osk.mainAction(); } },
    ]

    RowLayout {
        anchors.fill: parent
        spacing: 12

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 3
            columns: 4
            rowSpacing: 12
            columnSpacing: 12

            Repeater {
                model: root.tools

                delegate: DashboardCard {
                    id: tool
                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 96
                    pager: root.pager
                    staggerMs: root.staggerMs
                    animIndex: index
                    travelY: -60
                    tint: hover.hovered ? Appearance.colors.colLayer1Hover : Appearance.colors.colLayer1
                    Behavior on tint { ColorAnimation { duration: 150 } }

                    HoverHandler { id: hover }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 0

                        MaterialShapeWrappedMaterialSymbol {
                            shape: MaterialShape.Shape.Cookie6Sided
                            text: tool.modelData.icon
                            iconSize: 24
                            fill: 1
                            padding: 10
                            color: Appearance.colors.colSecondaryContainer
                            colSymbol: Appearance.colors.colOnSecondaryContainer
                        }
                        Item { Layout.fillHeight: true }
                        StyledText {
                            Layout.fillWidth: true
                            text: tool.modelData.name
                            font.pixelSize: Appearance.font.pixelSize.larger
                            font.weight: Font.DemiBold
                            color: Appearance.colors.colOnLayer1
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: tool.modelData.sub
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colSubtext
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

        DashboardCard {
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            Layout.minimumWidth: 300
            pager: root.pager
            staggerMs: root.staggerMs
            animIndex: root.tools.length
            travelX: 300
            clip: true

            PomodoroWidget {
                anchors.fill: parent
                anchors.margins: 8
            }
        }
    }
}
