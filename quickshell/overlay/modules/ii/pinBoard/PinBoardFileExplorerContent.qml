import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.models
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

Item {
    id: root
    signal closeRequested()

    property var quickDirectories: [
        {"name": Translation.tr("Home"), "path": Directories.home},
        {"name": Translation.tr("Documents"), "path": Directories.documents},
        {"name": Translation.tr("Downloads"), "path": Directories.downloads},
        {"name": Translation.tr("Pictures"), "path": Directories.pictures},
        {"name": Translation.tr("Videos"), "path": Directories.videos},
    ]

    function setExplorerDirectory(path) {
        const nicePath = String(path || "").trim()
        if (nicePath.length === 0)
            return
        explorerModel.folder = Qt.resolvedUrl(nicePath)
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.closeRequested()
            event.accepted = true
            return
        }

        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_O) {
            if (!filePickerProc.running)
                filePickerProc.running = true
            event.accepted = true
        }
    }

    Process {
        id: filePickerProc
        running: false
        command: [
            "bash", "-c",
            "if command -v zenity >/dev/null 2>&1; then zenity --file-selection --multiple --separator=$'\\n'; "
                + "elif command -v kdialog >/dev/null 2>&1; then kdialog --getopenfilename \"$HOME\" --multiple --separate-output; "
                + "elif command -v yad >/dev/null 2>&1; then yad --file --multiple --separator='\\n'; "
                + "else echo ''; fi"
        ]

        stdout: StdioCollector {
            id: pickerStdout
        }

        onExited: (exitCode, exitStatus) => {
            const lines = (pickerStdout.text || "")
                .split(/\r?\n/)
                .map(line => line.trim())
                .filter(line => line.length > 0)
            lines.forEach(path => PinBoard.addFromText(path))
        }
    }

    FolderListModelWithHistory {
        id: explorerModel
        folder: Qt.resolvedUrl(Directories.home)
        caseSensitive: false
        showDirs: true
        showFiles: true
        showDotAndDotDot: false
        showOnlyReadable: true
        sortField: FolderListModel.Name
        sortReversed: false
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.colors.colLayer0
        radius: Appearance.rounding.normal
        border.width: 1
        border.color: Appearance.colors.colLayer0Border

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("Pin Board File Explorer")
                    font.pixelSize: Appearance.font.pixelSize.normal
                }

                DialogButton {
                    buttonText: Config.options.pinBoard.useSystemFileDialog ? Translation.tr("System picker: on") : Translation.tr("System picker: off")
                    onClicked: Config.options.pinBoard.useSystemFileDialog = !Config.options.pinBoard.useSystemFileDialog
                }

                DialogButton {
                    buttonText: Translation.tr("Close")
                    onClicked: root.closeRequested()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: Config.options.pinBoard.useSystemFileDialog

                StyledText {
                    Layout.fillWidth: true
                    color: Appearance.colors.colSubtext
                    text: Translation.tr("System picker mode is active. Use the button to select files.")
                }

                DialogButton {
                    buttonText: Translation.tr("Pick files")
                    onClicked: {
                        if (!filePickerProc.running)
                            filePickerProc.running = true
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !Config.options.pinBoard.useSystemFileDialog
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    DialogButton {
                        buttonText: Translation.tr("Up")
                        onClicked: explorerModel.navigateUp()
                    }
                    DialogButton {
                        buttonText: Translation.tr("Back")
                        onClicked: explorerModel.navigateBack()
                    }
                    DialogButton {
                        buttonText: Translation.tr("Forward")
                        onClicked: explorerModel.navigateForward()
                    }

                    AddressBar {
                        Layout.fillWidth: true
                        directory: FileUtils.trimFileProtocol(explorerModel.folder.toString())
                        onNavigateToDirectory: path => root.setExplorerDirectory(path)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: root.quickDirectories
                        delegate: DialogButton {
                            required property var modelData
                            buttonText: modelData.name
                            onClicked: root.setExplorerDirectory(modelData.path)
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: Appearance.colors.colLayer1
                    radius: Appearance.rounding.small
                    border.width: 1
                    border.color: Appearance.colors.colOutlineVariant
                    clip: true

                    StyledListView {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 4
                        model: explorerModel

                        delegate: RippleButton {
                            required property var modelData
                            width: ListView.view.width
                            implicitHeight: 32
                            buttonRadius: Appearance.rounding.small
                            colBackgroundHover: Appearance.colors.colLayer2Hover
                            colBackground: Appearance.colors.colLayer1
                            colRipple: Appearance.colors.colLayer2Active

                            onClicked: {
                                if (modelData.fileIsDir)
                                    root.setExplorerDirectory(modelData.filePath)
                                else
                                    PinBoard.addFilePath(modelData.filePath)
                            }

                            contentItem: RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8

                                MaterialSymbol {
                                    text: modelData.fileIsDir ? "folder" : "draft"
                                    iconSize: Appearance.font.pixelSize.normal
                                    color: Appearance.colors.colOnLayer1
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    text: modelData.fileName
                                    elide: Text.ElideRight
                                    color: Appearance.colors.colOnLayer1
                                }

                                StyledText {
                                    text: modelData.fileIsDir ? Translation.tr("Open") : Translation.tr("Pin")
                                    color: Appearance.colors.colSubtext
                                    font.pixelSize: Appearance.font.pixelSize.small
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
