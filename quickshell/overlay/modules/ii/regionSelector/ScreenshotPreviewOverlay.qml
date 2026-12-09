import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// archane: screenshot preview, bottom-left - a floating card in the same style
// as the cheatsheet / notch cards. Slides in, shows for 5 s (the bar along the
// bottom counts down; hovering pauses it).
//
// The thumbnail is the saved screenshot itself (or a temp copy when Settings
// has no save folder), so Edit / Open / Delete act on the real file.
// Thumbnail: click edits · middle-click deletes · drag it into an app to share.
PanelWindow {
    id: root

    required property var targetScreen
    screen: targetScreen

    property string imagePath: ""
    property real reloadCounter: 0
    readonly property int timeoutMs: 5000

    // Saved to the screenshot folder, or only copied (temp file)?
    readonly property bool isSaved: imagePath.length > 0 && !imagePath.startsWith(Directories.screenshotTemp)
    readonly property string fileName: imagePath.split("/").pop()
    readonly property string folder: imagePath.substring(0, imagePath.lastIndexOf("/"))

    anchors {
        left: true
        bottom: true
    }
    implicitWidth: card.implicitWidth + 2 * margin
    implicitHeight: card.implicitHeight + 2 * margin
    readonly property real margin: 16

    color: "transparent"
    visible: imagePath.length > 0 || card.opacity > 0
    mask: Region { item: card }

    WlrLayershell.namespace: "quickshell:screenshotPreview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    Connections {
        target: ScreenshotPreview
        function onImageSaved(path, screenName) {
            if (screenName.length === 0 || screenName === root.targetScreen.name) {
                root.imagePath = path
                root.reloadCounter += 1
                root.copied = false
                countdown.restart()
            }
        }
    }

    // Auto-dismiss, paused while hovered.
    NumberAnimation {
        id: countdown
        target: progress
        property: "fraction"
        from: 1
        to: 0
        duration: root.timeoutMs
        paused: running && hover.hovered
        onFinished: root.dismiss()
    }

    function dismiss() {
        countdown.stop()
        root.imagePath = ""
        if (ScreenshotPreview.sourceScreen === root.targetScreen.name)
            ScreenshotPreview.clear()
    }

    function quoted() { return root.imagePath.replace(/'/g, "'\\''") }

    property bool copied: false
    Timer { id: copiedTimer; interval: 1200; onTriggered: root.copied = false }
    function copyToClipboard() {
        if (root.imagePath.length === 0) return
        Quickshell.execDetached(["bash", "-c", `wl-copy --type image/png < '${root.quoted()}'`])
        root.copied = true
        copiedTimer.restart()
    }

    function openInEditor() {
        if (root.imagePath.length === 0) return
        const escaped = root.quoted()
        // Satty when chosen in Settings, otherwise Gradia if installed, else Swappy.
        const command = Config.options.regionSelector.annotation.useSatty
            ? `( satty -f '${escaped}' </dev/null >/dev/null 2>&1 & )`
            : `( (if command -v gradia >/dev/null 2>&1; then gradia '${escaped}'; `
              + `elif flatpak info be.alexandervanhee.gradia >/dev/null 2>&1; then flatpak run be.alexandervanhee.gradia '${escaped}'; `
              + `else swappy -f '${escaped}'; fi) </dev/null >/dev/null 2>&1 & )`
        Quickshell.execDetached(["bash", "-c", command])
        root.dismiss()
    }

    function openFolder() {
        if (!root.isSaved) return
        Quickshell.execDetached(["xdg-open", root.folder])
        root.dismiss()
    }

    function deleteImage() {
        if (root.imagePath.length === 0) return
        Quickshell.execDetached(["rm", "-f", root.imagePath])
        root.dismiss()
    }

    // One action: icon + label pill.
    component ActionButton: RippleButton {
        id: action
        property string iconName
        property string labelText
        property bool danger: false
        Layout.fillWidth: true
        implicitHeight: 34
        buttonRadius: Appearance.rounding.full
        colBackground: danger ? Appearance.colors.colErrorContainer : Appearance.colors.colLayer2
        colBackgroundHover: danger ? Appearance.colors.colErrorContainerHover : Appearance.colors.colLayer2Hover
        colRipple: danger ? Appearance.colors.colErrorContainerActive : Appearance.colors.colLayer2Active
        contentItem: RowLayout {
            spacing: 5
            Item { Layout.fillWidth: true }
            MaterialSymbol {
                text: action.iconName
                iconSize: Appearance.font.pixelSize.normal
                fill: 1
                color: action.danger ? Appearance.colors.colOnErrorContainer : Appearance.colors.colOnLayer2
            }
            StyledText {
                text: action.labelText
                font.pixelSize: Appearance.font.pixelSize.small
                color: action.danger ? Appearance.colors.colOnErrorContainer : Appearance.colors.colOnLayer2
            }
            Item { Layout.fillWidth: true }
        }
    }

    StyledRectangularShadow { target: card }

    Rectangle {
        id: card
        x: root.margin + (root.imagePath.length > 0 ? 0 : -40)
        y: root.margin
        implicitWidth: 380
        implicitHeight: content.implicitHeight + 28
        color: Appearance.colors.colLayer0
        border.width: 1
        border.color: Appearance.colors.colLayer0Border
        radius: Appearance.rounding.windowRounding
        clip: true

        opacity: root.imagePath.length > 0 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        HoverHandler { id: hover }

        ColumnLayout {
            id: content
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 14
            }
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                MaterialShapeWrappedMaterialSymbol {
                    shape: MaterialShape.Shape.Cookie6Sided
                    text: "screenshot_region"
                    iconSize: 18
                    fill: 1
                    padding: 7
                    color: Appearance.colors.colSecondaryContainer
                    colSymbol: Appearance.colors.colOnSecondaryContainer
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StyledText {
                        Layout.fillWidth: true
                        text: root.copied ? Translation.tr("Copied to clipboard")
                            : root.isSaved ? Translation.tr("Screenshot saved") : Translation.tr("Screenshot copied")
                        font.pixelSize: Appearance.font.pixelSize.normal
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colOnLayer0
                        elide: Text.ElideRight
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: root.isSaved ? root.fileName : Translation.tr("In your clipboard")
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: Appearance.colors.colSubtext
                        elide: Text.ElideMiddle
                    }
                }
                RippleButton {
                    implicitWidth: 30
                    implicitHeight: 30
                    buttonRadius: Appearance.rounding.full
                    onClicked: root.dismiss()
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: "close"
                        iconSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnLayer0
                    }
                }
            }

            // Thumbnail
            ClippingRectangle {
                id: thumb
                Layout.fillWidth: true
                readonly property real ratio: img.sourceSize.width > 0 ? img.sourceSize.height / img.sourceSize.width : 0.6
                Layout.preferredHeight: Math.min(200, Math.max(90, width * ratio))
                radius: Appearance.rounding.normal
                color: Appearance.colors.colLayer1

                Image {
                    id: img
                    anchors.fill: parent
                    source: root.imagePath.length > 0 ? `file://${root.imagePath}?cb=${root.reloadCounter}` : ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                    mipmap: true
                }

                Item {
                    id: dragTarget
                    Drag.active: dragArea.drag.active
                    Drag.dragType: Drag.Automatic
                    Drag.supportedActions: Qt.CopyAction
                    Drag.mimeData: ({ "text/uri-list": `file://${root.imagePath}` })
                    Drag.imageSource: img.source
                }

                // Hover: edit hint
                Rectangle {
                    anchors.fill: parent
                    color: Appearance.colors.colScrim ?? "#000000"
                    opacity: dragArea.containsMouse ? 0.35 : 0
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                }
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "edit"
                    iconSize: 28
                    color: "white"
                    opacity: dragArea.containsMouse ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                }

                MouseArea {
                    id: dragArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    drag.target: dragTarget
                    onClicked: mouse => {
                        if (mouse.button === Qt.MiddleButton) root.deleteImage()
                        else root.openInEditor()
                    }
                }
            }

            // Actions
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                ActionButton {
                    iconName: root.copied ? "check" : "content_copy"
                    labelText: root.copied ? Translation.tr("Copied") : Translation.tr("Copy")
                    onClicked: root.copyToClipboard()
                }
                ActionButton {
                    iconName: "edit"
                    labelText: Translation.tr("Edit")
                    onClicked: root.openInEditor()
                }
                ActionButton {
                    visible: root.isSaved
                    iconName: "folder_open"
                    labelText: Translation.tr("Folder")
                    onClicked: root.openFolder()
                }
                ActionButton {
                    iconName: "delete"
                    labelText: Translation.tr("Delete")
                    danger: true
                    onClicked: root.deleteImage()
                }
            }
        }

        // Time until it closes (pauses while hovered)
        Rectangle {
            id: progress
            property real fraction: 1
            anchors {
                left: parent.left
                bottom: parent.bottom
                leftMargin: card.radius
            }
            height: 3
            radius: 1.5
            width: (card.width - 2 * card.radius) * fraction
            color: Appearance.colors.colPrimary
            opacity: 0.7
        }
    }
}
