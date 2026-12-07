pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// archane: power profile picker for the notch's Quick settings, styled like
// pC's other sidebar dialogs (Wi-Fi, Bluetooth, …).
WindowDialog {
    id: root

    readonly property var profiles: [
        { profile: PowerProfile.PowerSaver, name: Translation.tr("Power saver"), sub: Translation.tr("Longer battery, lower performance"), icon: "energy_savings_leaf", available: true },
        { profile: PowerProfile.Balanced, name: Translation.tr("Balanced"), sub: Translation.tr("The default"), icon: "airwave", available: true },
        { profile: PowerProfile.Performance, name: Translation.tr("Performance"), sub: Translation.tr("Faster, more heat and power"), icon: "local_fire_department", available: PowerProfiles.hasPerformanceProfile },
    ]

    WindowDialogTitle {
        text: Translation.tr("Power profile")
    }
    WindowDialogSeparator {}

    Repeater {
        model: root.profiles.filter(p => p.available)

        delegate: RippleButton {
            id: option
            required property var modelData
            readonly property bool current: PowerProfiles.profile === modelData.profile

            Layout.fillWidth: true
            implicitHeight: 56
            buttonRadius: Appearance.rounding.normal
            toggled: current
            colBackground: "transparent"
            colBackgroundToggled: Appearance.colors.colSecondaryContainer
            colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
            onClicked: PowerProfiles.profile = modelData.profile

            contentItem: RowLayout {
                spacing: 12
                MaterialShapeWrappedMaterialSymbol {
                    Layout.leftMargin: 6
                    shape: MaterialShape.Shape.Cookie6Sided
                    text: option.modelData.icon
                    iconSize: 20
                    fill: 1
                    padding: 8
                    color: option.current ? Appearance.colors.colPrimary : Appearance.colors.colSecondaryContainer
                    colSymbol: option.current ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSecondaryContainer
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StyledText {
                        text: option.modelData.name
                        font.weight: Font.DemiBold
                        color: option.current ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer1
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: option.modelData.sub
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: Appearance.colors.colSubtext
                    }
                }
                MaterialSymbol {
                    Layout.rightMargin: 8
                    visible: option.current
                    text: "check"
                    iconSize: 20
                    color: Appearance.colors.colPrimary
                }
            }
        }
    }

    WindowDialogSeparator {}
    WindowDialogButtonRow {
        Item { Layout.fillWidth: true }
        DialogButton {
            buttonText: Translation.tr("Done")
            onClicked: root.dismiss()
        }
    }
}
