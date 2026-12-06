import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Item {
    id: root
    signal closeRequested()
    signal openExplorerRequested()

    property int padding: 14
    property string quickInput: ""
    property bool showDropHint: dropArea.containsDrag
    property bool draggingPin: false
    property var reversedPins: PinBoard.list.map((item, index) => {
        return Object.assign({}, item, { "originalIndex": index })
    }).reverse()
    property int gridColumns: 3
    property int gridSpacing: 8

    function pinTypeLabel(pin) {
        switch (pin.type) {
        case "file":
            return Translation.tr("File")
        case "link":
            return Translation.tr("Link")
        default:
            return Translation.tr("Text")
        }
    }

    function pinTypeIcon(pin) {
        switch (pin.type) {
        case "file":
            return fileIconForPath(pin.content)
        case "link":
            return "language"
        default:
            return "notes"
        }
    }

    function fileNameFromPath(path) {
        const value = String(path || "").trim()
        if (value.length === 0)
            return ""
        const parts = value.split("/")
        return parts[parts.length - 1] || value
    }

    function fileExtension(path) {
        const name = fileNameFromPath(path).toLowerCase()
        const index = name.lastIndexOf(".")
        if (index < 0 || index === name.length - 1)
            return ""
        return name.slice(index + 1)
    }

    function fileIconForPath(path) {
        const ext = fileExtension(path)
        if (["pdf"].includes(ext))
            return "picture_as_pdf"
        if (["png", "jpg", "jpeg", "webp", "avif", "bmp", "gif", "svg"].includes(ext))
            return "image"
        if (["mp4", "mkv", "webm", "mov", "avi"].includes(ext))
            return "movie"
        if (["mp3", "flac", "wav", "ogg", "m4a"].includes(ext))
            return "audio_file"
        if (["zip", "tar", "gz", "xz", "7z", "rar"].includes(ext))
            return "folder_zip"
        if (["txt", "md", "json", "yaml", "yml", "toml", "ini", "conf", "log"].includes(ext))
            return "description"
        return "draft"
    }

    function pinTitle(pin) {
        if (!pin)
            return ""
        if (pin.type === "file")
            return fileNameFromPath(pin.content)
        if (pin.type === "link")
            return StringUtils.getDomain(String(pin.content || "")) || String(pin.content || "")
        return String(pin.content || "")
    }

    function maskedText(value) {
        const text = String(value || "")
        if (text.length === 0)
            return ""
        return "*".repeat(Math.max(4, text.length))
    }

    function visiblePinTitle(pin) {
        const title = root.pinTitle(pin)
        if (!Boolean(pin?.hidden))
            return title
        return root.maskedText(title)
    }

    function openPin(pin) {
        if (!pin)
            return

        if (pin.type === "file") {
            const nicePath = String(pin.content || "")
            if (nicePath.length > 0)
                Qt.openUrlExternally(`file://${encodeURI(nicePath)}`)
            return
        }

        if (pin.type === "link") {
            Qt.openUrlExternally(String(pin.content || ""))
            return
        }

        Quickshell.clipboardText = String(pin.content || "")
    }

    function addInput() {
        PinBoard.addFromInput(root.quickInput)
        root.quickInput = ""
    }

    function addClipboard() {
        PinBoard.addFromInput(Quickshell.clipboardText)
    }

    function unlockedPinCount() {
        return PinBoard.list.filter(pin => !Boolean(pin?.locked)).length
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            root.closeRequested()
            event.accepted = true
            return
        }

        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_V) {
            root.addClipboard()
            event.accepted = true
            return
        }

        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_O) {
            root.openExplorerRequested()
            event.accepted = true
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.colors.colLayer0
        radius: Appearance.rounding.normal
        border.width: 1
        border.color: Appearance.colors.colLayer0Border

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.padding
            spacing: 10

            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("Pin Board")
                    font.pixelSize: Appearance.font.pixelSize.large
                    color: Appearance.colors.colOnLayer0
                }

                RippleButton { // Close button
                    id: closeButton
                    focus: root.visible
                    implicitWidth: 40
                    implicitHeight: 40
                    buttonRadius: Appearance.rounding.full
                  

                    onClicked: root.closeRequested()

                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: Appearance.font.pixelSize.title
                        text: "close"
                    }
                }

            }
            RowLayout {
                Layout.fillWidth: true

                TextField {
                    id: quickInputField
                    Layout.fillWidth: true
                    text: root.quickInput
                    placeholderText: Translation.tr("Paste or type a path, URL, or text")
                    onTextChanged: root.quickInput = text
                    onAccepted: root.addInput()
                }
                DialogButton {
                    buttonText: Translation.tr("Add")
                    enabled: root.quickInput.trim().length > 0
                    onClicked: root.addInput()
                }
            }



            RowLayout {
                Layout.fillWidth: true
                spacing: 6

              
                DialogButton {
                    buttonText: Translation.tr("Paste")
                    onClicked: root.addClipboard()
                }
                DialogButton {
                    buttonText: Translation.tr("Files")
                    onClicked: root.openExplorerRequested()
                }
                Item { Layout.fillWidth: true }
                DialogButton {
                    buttonText: Translation.tr("Clear")
                    enabled: root.unlockedPinCount() > 0
                    onClicked: PinBoard.clear()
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

                GridView {
                    id: pinGrid
                    anchors.fill: parent
                    anchors.margins: 6
                    cellWidth: Math.floor((width - root.gridSpacing * (root.gridColumns - 1)) / root.gridColumns)
                    cellHeight: 140
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: true
                    ScrollBar.vertical: StyledScrollBar {}
                    model: ScriptModel {
                        values: root.reversedPins
                    }

                    delegate: Rectangle {
                        id: pinTile
                        required property var modelData
                        width: pinGrid.cellWidth - root.gridSpacing
                        height: pinGrid.cellHeight - root.gridSpacing
                        radius: Appearance.rounding.small
                        color: Appearance.colors.colLayer2
                        border.width: 1
                        border.color: containsMouse ? Appearance.colors.colPrimary : Appearance.colors.colOutlineVariant
                        property string dragText: String(modelData.content || "")
                        property string dragUri: modelData.type === "file" ? `file://${encodeURI(dragText)}` : dragText
                        property var dragMimeData: modelData.type === "text"
                            ? ({ "text/plain": dragText })
                            : ({ "text/plain": dragText, "text/uri-list": dragUri })
                        property bool containsMouse: tileArea.containsMouse
                        readonly property bool locked: Boolean(modelData.locked)
                        readonly property bool hidden: Boolean(modelData.hidden)

                        Behavior on border.color {
                            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                        }

                        Drag.active: dragHandler.active
                        Drag.dragType: Drag.Automatic
                        Drag.hotSpot.x: dragHandleContainer.width / 2
                        Drag.hotSpot.y: dragHandleContainer.height / 2
                        Drag.supportedActions: Qt.CopyAction
                        Drag.mimeData: dragMimeData

                        MouseArea {
                            id: tileArea
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            onClicked: root.openPin(modelData)
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 4

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                Rectangle {
                                    id: typeIconContainer
                                    anchors.centerIn: parent
                                    width: 42
                                    height: 42
                                    radius: 21
                                    color: Appearance.colors.colLayer1
                                }

                                Favicon {
                                    anchors.centerIn: parent
                                    visible: modelData.type === "link"
                                    size: 32
                                    url: String(modelData.content || "")
                                    displayText: root.visiblePinTitle(modelData)
                                }

                                MaterialSymbol {
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    visible: modelData.type === "link"
                                    text: "language"
                                    iconSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colSubtext
                                }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    visible: modelData.type !== "link"
                                    text: root.pinTypeIcon(modelData)
                                    iconSize: 30
                                    color: Appearance.colors.colOnLayer1
                                }

                                MaterialSymbol {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    visible: pinTile.locked
                                    text: "lock"
                                    iconSize: Appearance.font.pixelSize.normal
                                    color: Appearance.colors.colSubtext
                                }

                                RippleButton {
                                    width: 20
                                    height: 20
                                    anchors.right: typeIconContainer.right
                                    anchors.bottom: typeIconContainer.bottom
                                    buttonRadius: Appearance.rounding.full
                                    colBackground: Appearance.colors.colLayer1
                                    colBackgroundHover: Appearance.colors.colLayer1Hover
                                    colRipple: Appearance.colors.colLayer1Active
                                    onClicked: PinBoard.toggleHidden(modelData.originalIndex)
                                    contentItem: MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: pinTile.hidden ? "visibility" : "visibility_off"
                                        iconSize: Appearance.font.pixelSize.small
                                        color: Appearance.colors.colOnLayer1
                                    }
                                }

                            Item {
                                id: dragHandleContainer
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    width: 20
                                    height: 20

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    text: "drag_indicator"
                                        iconSize: Appearance.font.pixelSize.normal
                                    color: Appearance.colors.colSubtext
                                }

                                DragHandler {
                                    id: dragHandler
                                    target: null
                                    acceptedButtons: Qt.LeftButton
                                    onActiveChanged: {
                                        root.draggingPin = active
                                    }
                                }
                            }
                            }

                            Item {
                                Layout.fillWidth: true
                                implicitHeight: titleText.implicitHeight

                                StyledText {
                                    id: titleText
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: Appearance.colors.colOnLayer1
                                    horizontalAlignment: Text.AlignHCenter
                                    text: root.visiblePinTitle(modelData)
                                    wrapMode: Text.NoWrap
                                    maximumLineCount: 1
                                    elide: Text.ElideRight
                                }

                                MouseArea {
                                    id: titleHoverArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.NoButton
                                }

                                StyledToolTip {
                                    text: root.visiblePinTitle(modelData)
                                    extraVisibleCondition: titleHoverArea.containsMouse
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Appearance.colors.colSubtext
                                horizontalAlignment: Text.AlignHCenter
                                text: root.pinTypeLabel(modelData)
                                elide: Text.ElideRight
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                RippleButton {
                                    Layout.fillWidth: true
                                    implicitHeight: 26
                                    buttonRadius: Appearance.rounding.verysmall
                                    colBackground: Appearance.colors.colLayer1
                                    colBackgroundHover: Appearance.colors.colLayer1Hover
                                    colRipple: Appearance.colors.colLayer1Active
                                    onClicked: root.openPin(modelData)
                                    contentItem: Item {
                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            text: modelData.type === "text" ? "content_copy" : "open_in_new"
                                            iconSize: Appearance.font.pixelSize.normal
                                            color: Appearance.colors.colOnLayer1
                                        }
                                    }
                                }

                                RippleButton {
                                    Layout.fillWidth: true
                                    implicitHeight: 26
                                    buttonRadius: Appearance.rounding.verysmall
                                    colBackground: Appearance.colors.colLayer1
                                    colBackgroundHover: Appearance.colors.colLayer1Hover
                                    colRipple: Appearance.colors.colLayer1Active
                                    enabled: !pinTile.locked
                                    onClicked: PinBoard.removeItem(modelData.originalIndex)
                                    contentItem: Item {
                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            text: "delete_forever"
                                            iconSize: Appearance.font.pixelSize.normal
                                            color: Appearance.colors.colOnLayer1
                                        }
                                    }
                                }

                                RippleButton {
                                    Layout.fillWidth: true
                                    implicitHeight: 26
                                    buttonRadius: Appearance.rounding.verysmall
                                    colBackground: Appearance.colors.colLayer1
                                    colBackgroundHover: Appearance.colors.colLayer1Hover
                                    colRipple: Appearance.colors.colLayer1Active
                                    onClicked: PinBoard.toggleLocked(modelData.originalIndex)
                                    contentItem: Item {
                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            text: pinTile.locked ? "lock_open" : "lock"
                                            iconSize: Appearance.font.pixelSize.normal
                                            color: Appearance.colors.colOnLayer1
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    anchors.fill: parent
                    visible: PinBoard.list.length === 0

                    StyledText {
                        anchors.centerIn: parent
                        color: Appearance.colors.colSubtext
                        text: Translation.tr("No pin board items yet")
                    }
                }
            }
        }

        DropArea {
            id: dropArea
            anchors.fill: parent

            onDropped: event => {
                if (event.hasUrls && event.urls) {
                    for (const droppedUrl of event.urls)
                        PinBoard.addFromText(String(droppedUrl))
                    event.accepted = true
                    return
                }

                if (event.text && event.text.length > 0) {
                    PinBoard.addFromInput(event.text)
                    event.accepted = true
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: root.showDropHint
            radius: parent.radius
            color: ColorUtils.transparentize(Appearance.colors.colPrimaryContainer, 0.7)
            border.width: 2
            border.color: Appearance.colors.colPrimary

            StyledText {
                anchors.centerIn: parent
                text: Translation.tr("Drop to pin")
                color: Appearance.m3colors.m3onPrimaryContainer
                font.pixelSize: Appearance.font.pixelSize.large
            }
        }
    }
}
