import QtQuick

/**
 * Rectangle whose colour never snaps. Port of caelestia's StyledRect.qml.
 */
Rectangle {
    color: "transparent"

    Behavior on color {
        CAnim {}
    }
}
