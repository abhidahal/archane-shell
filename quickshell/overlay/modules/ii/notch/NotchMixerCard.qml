pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarRight.volumeMixer

// archane: full audio output / input control for the notch's Media tab, as an
// end4-pC dashboard card: device, mute, master volume, per-app volumes
// (pC's VolumeDialogContent) and a Details button for the full mixer app.
DashboardCard {
    id: card

    required property bool isSink
    readonly property var node: isSink ? Audio.sink : Audio.source
    readonly property bool muted: node?.audio?.muted ?? false

    clip: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            MaterialShapeWrappedMaterialSymbol {
                shape: MaterialShape.Shape.Cookie6Sided
                text: card.isSink ? (card.muted ? "volume_off" : "volume_up") : (card.muted ? "mic_off" : "mic")
                iconSize: 20
                fill: 1
                padding: 8
                color: card.muted ? Appearance.colors.colSecondaryContainer : Appearance.colors.colPrimary
                colSymbol: card.muted ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnPrimary
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    text: card.isSink ? Translation.tr("Output") : Translation.tr("Input")
                    font.pixelSize: Appearance.font.pixelSize.larger
                    font.weight: Font.DemiBold
                    color: Appearance.colors.colOnLayer1
                }
                StyledText {
                    Layout.fillWidth: true
                    text: card.node ? Audio.friendlyDeviceName(card.node) : Translation.tr("No device")
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                }
            }
            RippleButton {
                implicitWidth: 34
                implicitHeight: 34
                buttonRadius: 17
                toggled: card.muted
                colBackgroundToggled: Appearance.colors.colErrorContainer
                colBackgroundToggledHover: Appearance.colors.colErrorContainerHover ?? Appearance.colors.colErrorContainer
                enabled: card.node?.audio !== undefined
                onClicked: card.node.audio.muted = !card.node.audio.muted
                contentItem: MaterialSymbol {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: card.isSink ? "volume_off" : "mic_off"
                    iconSize: 18
                    color: card.muted ? Appearance.colors.colOnErrorContainer : Appearance.colors.colSubtext
                }
                StyledToolTip { text: card.muted ? Translation.tr("Unmute") : Translation.tr("Mute") }
            }
            RippleButton {
                implicitWidth: 34
                implicitHeight: 34
                buttonRadius: 17
                onClicked: {
                    GlobalStates.notchOpen = false;
                    Quickshell.execDetached(["bash", "-c", `${Config.options.apps.volumeMixer}`]);
                }
                contentItem: MaterialSymbol {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "open_in_new"
                    iconSize: 18
                    color: Appearance.colors.colSubtext
                }
                StyledToolTip { text: Translation.tr("Open the full mixer") }
            }
        }

        // Master volume
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            StyledSlider {
                id: master
                Layout.fillWidth: true
                configuration: StyledSlider.Configuration.S
                value: card.node?.audio?.volume ?? 0
                onMoved: if (card.node?.audio) card.node.audio.volume = value
                enabled: !card.muted
                opacity: card.muted ? 0.5 : 1
            }
            StyledText {
                Layout.preferredWidth: 38
                horizontalAlignment: Text.AlignRight
                text: `${Math.round((card.node?.audio?.volume ?? 0) * 100)}%`
                font.pixelSize: Appearance.font.pixelSize.small
                font.features: { "tnum": 1 }
                color: Appearance.colors.colSubtext
            }
        }

        // Per-app volumes + device picker (pC's mixer). Its list uses negative
        // margins meant for a dialog, so give it a little inset here.
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            VolumeDialogContent {
                anchors {
                    fill: parent
                    topMargin: 22
                    leftMargin: 4
                    rightMargin: 4
                }
                isSink: card.isSink
                spacing: 32 // its list has a -16 bottom margin meant for dialogs
            }
        }
    }
}
