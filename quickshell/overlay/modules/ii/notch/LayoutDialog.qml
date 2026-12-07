pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// archane: Hyprland window layout picker (dwindle / master / scrolling) for the
// notch's Quick settings, styled like pC's sidebar dialogs.
WindowDialog {
    id: root

    readonly property var descriptions: ({
        "dwindle": Translation.tr("Binary tree splits, like bspwm"),
        "master": Translation.tr("One master window, the rest stacked"),
        "scrolling": Translation.tr("Columns on an endless scrolling strip"),
    })

    WindowDialogTitle {
        text: Translation.tr("Window layout")
    }
    WindowDialogSeparator {}

    Repeater {
        model: CompositorLayout.availableLayouts

        delegate: RippleButton {
            id: option
            required property string modelData
            readonly property bool current: CompositorLayout.currentLayout === modelData

            Layout.fillWidth: true
            implicitHeight: 56
            buttonRadius: Appearance.rounding.normal
            toggled: current
            colBackground: "transparent"
            colBackgroundToggled: Appearance.colors.colSecondaryContainer
            colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
            onClicked: CompositorLayout.setLayout(modelData)

            contentItem: RowLayout {
                spacing: 12
                MaterialShapeWrappedMaterialSymbol {
                    Layout.leftMargin: 6
                    shape: MaterialShape.Shape.Cookie6Sided
                    text: CompositorLayout.iconFor(option.modelData)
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
                        text: CompositorLayout.displayNameFor(option.modelData)
                        font.weight: Font.DemiBold
                        color: option.current ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer1
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: root.descriptions[option.modelData] ?? ""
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
