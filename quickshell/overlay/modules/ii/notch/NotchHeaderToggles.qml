pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.models.quickToggles

// archane: compact system toggles for the notch Home header line (top right):
// Docker, Keep awake, window layout, power profile. Click runs the toggle's
// action; right-click opens the picker (layout, power profile). Hover for the
// current state.
RowLayout {
    id: root
    spacing: 8

    DockerToggle { id: docker }
    IdleInhibitorToggle { id: idle }
    CompositorLayoutToggle { id: layout }
    PowerProfilesToggle { id: power }

    readonly property var items: [
        { model: docker, active: Docker.runningCount > 0, badge: Docker.runningCount,
          tip: `${Translation.tr("Docker")} · ${docker.statusText}`, closeFirst: true },
        { model: idle, active: Idle.inhibit, badge: 0,
          tip: Idle.inhibit ? Translation.tr("Keep awake: on") : Translation.tr("Keep awake: off") },
        { model: layout, active: false, badge: 0, detail: "layout",
          tip: `${Translation.tr("Window layout")}: ${layout.statusText} · ${Translation.tr("right-click to choose")}` },
        { model: power, active: power.toggled, badge: 0, detail: "powerProfile",
          tip: `${Translation.tr("Power profile")}: ${power.statusText} · ${Translation.tr("right-click to choose")}` },
    ]

    Repeater {
        model: root.items

        delegate: RippleButton {
            id: button
            required property var modelData
            visible: modelData.model.available ?? true
            implicitWidth: 48
            implicitHeight: 48
            buttonRadius: modelData.active ? 16 : 24
            toggled: modelData.active
            colBackground: Appearance.colors.colSecondaryContainer
            colBackgroundHover: Appearance.colors.colSecondaryContainerHover
            colBackgroundToggled: Appearance.colors.colPrimary
            colBackgroundToggledHover: Appearance.colors.colPrimaryHover
            Behavior on buttonRadius { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            onClicked: {
                if (modelData.closeFirst) GlobalStates.notchOpen = false;
                modelData.model.mainAction();
            }
            altAction: () => { if (modelData.detail) GlobalStates.notchDetail = modelData.detail; }

            contentItem: MaterialSymbol {
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: button.modelData.model.icon
                iconSize: 22
                fill: button.modelData.active ? 1 : 0
                color: button.modelData.active ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSecondaryContainer
            }

            Rectangle {
                visible: button.modelData.badge > 0
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: -3
                anchors.rightMargin: -3
                implicitWidth: Math.max(18, badgeText.implicitWidth + 8)
                implicitHeight: 18
                radius: 9
                color: Appearance.m3colors.m3surfaceContainerHighest
                StyledText {
                    id: badgeText
                    anchors.centerIn: parent
                    text: button.modelData.badge
                    font.pixelSize: Appearance.font.pixelSize.smallest
                    font.weight: Font.Bold
                    color: Appearance.m3colors.m3onSurface
                }
            }

            StyledToolTip { text: button.modelData.tip }
        }
    }
}
