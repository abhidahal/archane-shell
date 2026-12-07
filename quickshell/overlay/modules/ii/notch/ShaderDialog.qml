import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel

WindowDialog {
    id: root
    backgroundHeight: 600

    readonly property url shaderFolderUrl: Qt.resolvedUrl(HyprlandAntiFlashbangShader.shadersDirectory)

    WindowDialogTitle {
        text: Translation.tr("Screen shaders")
    }

    WindowDialogSeparator {}

    ListView {
        id: shaderList
        Layout.fillHeight: true
        Layout.fillWidth: true
        Layout.topMargin: -15
        Layout.bottomMargin: -16
        Layout.leftMargin: -Appearance.rounding.large
        Layout.rightMargin: -Appearance.rounding.large
        clip: true
        spacing: 0

        model: FolderListModel {
            id: shaderModel
            folder: root.shaderFolderUrl
            caseSensitive: false
            showDirs: false
            showDotAndDotDot: false
            showHidden: false
            showOnlyReadable: true
            nameFilters: ["*.glsl", "*.frag", "*.shader"]
            sortField: FolderListModel.Name
            sortReversed: false
        }

        delegate: DialogListItem {
            required property int index

            readonly property string shaderPath: FileUtils.trimFileProtocol(shaderModel.get(index, "filePath") || shaderModel.get(index, "fileURL"))
            readonly property string shaderFileName: shaderModel.get(index, "fileName") || FileUtils.fileNameForPath(shaderPath)
            readonly property bool isCurrent: HyprlandAntiFlashbangShader.isCurrentShader(shaderPath)

            width: ListView.view.width
            active: isCurrent
            onClicked: HyprlandAntiFlashbangShader.applyShader(shaderPath)

            contentItem: RowLayout {
                spacing: 10

                MaterialSymbol {
                    iconSize: Appearance.font.pixelSize.larger
                    fill: 1
                    text: isCurrent ? "check_circle" : "radio_button_unchecked"
                    color: isCurrent ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                }

                StyledText {
                    Layout.fillWidth: true
                    text: FileUtils.trimFileExt(shaderFileName)
                    elide: Text.ElideRight
                }
            }
        }
    }

    WindowDialogSeparator {}

    WindowDialogButtonRow {
        DialogButton {
            buttonText: Translation.tr("Disable shader")
            onClicked: HyprlandAntiFlashbangShader.disable()
        }

        Item {
            Layout.fillWidth: true
        }

        DialogButton {
            buttonText: Translation.tr("Done")
            onClicked: root.dismiss()
        }
    }
}
