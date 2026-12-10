import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// archane: Google Calendar account card for Settings → Services → Google
// Calendar: OAuth client, connect / sync / disconnect, and which calendars to
// show. The toggles (enable, auto sync, show events, notify) are regular
// cards next to it. Service: services/GoogleCalendarEvents.qml.
DashboardCard {
    id: root

    property string title: ""
    property string icon: "event"
    property var tileShape: MaterialShape.Shape.Cookie9Sided

    tint: Appearance.colors.colSecondaryContainer

    readonly property bool connected: GoogleCalendarEvents.providerReady
    readonly property string status: GoogleCalendarEvents.lastError.trim() !== "" ? GoogleCalendarEvents.lastError
        : GoogleCalendarEvents.statusMessage !== "" ? GoogleCalendarEvents.statusMessage
        : connected ? Translation.tr("Connected")
        : GoogleCalendarEvents.oauthClientId.trim() === "" ? Translation.tr("Add your OAuth client ID, then Connect")
        : Translation.tr("Not connected")

    component Field: Rectangle {
        id: field
        property alias text: input.text
        property string placeholder: ""
        property bool secret: false
        signal committed(string value)
        Layout.fillWidth: true
        implicitHeight: 34
        radius: Appearance.rounding.small
        color: Qt.rgba(1, 1, 1, 0.12)
        border.width: input.activeFocus ? 2 : 0
        border.color: Appearance.colors.colSecondary

        StyledText {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text.length === 0
            text: field.placeholder
            color: Appearance.colors.colSubtext
            font.pixelSize: Appearance.font.pixelSize.small
        }
        StyledTextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            verticalAlignment: TextInput.AlignVCenter
            font.pixelSize: Appearance.font.pixelSize.small
            echoMode: field.secret && !activeFocus ? TextInput.Password : TextInput.Normal
            onEditingFinished: field.committed(text)
        }
    }

    component ActionButton: RippleButton {
        id: action
        property string label: ""
        property string symbol: ""
        property bool primary: false
        implicitHeight: 32
        horizontalPadding: 12
        buttonRadius: 16
        opacity: enabled ? 1 : 0.5
        colBackground: primary ? Appearance.colors.colSecondary : Qt.rgba(1, 1, 1, 0.12)
        colBackgroundHover: primary ? Appearance.colors.colSecondaryHover : Qt.rgba(1, 1, 1, 0.2)
        contentItem: RowLayout {
            spacing: 6
            MaterialSymbol {
                text: action.symbol
                iconSize: 16
                color: action.primary ? Appearance.colors.colOnSecondary : Appearance.colors.colOnSecondaryContainer
            }
            StyledText {
                text: action.label
                font.pixelSize: Appearance.font.pixelSize.small
                color: action.primary ? Appearance.colors.colOnSecondary : Appearance.colors.colOnSecondaryContainer
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            MaterialShapeWrappedMaterialSymbol {
                shape: root.tileShape
                text: root.icon
                iconSize: 22
                fill: 1
                padding: 9
                color: Appearance.colors.colSecondary
                colSymbol: Appearance.colors.colOnSecondary
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    text: root.title
                    font.pixelSize: Appearance.font.pixelSize.normal
                    font.weight: Font.DemiBold
                    color: Appearance.colors.colOnSecondaryContainer
                    elide: Text.ElideRight
                }
                StyledText {
                    Layout.fillWidth: true
                    text: root.status
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: GoogleCalendarEvents.lastError.trim() !== "" ? Appearance.m3colors.m3error : Appearance.colors.colSubtext
                    elide: Text.ElideRight
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Field {
                placeholder: Translation.tr("OAuth client ID")
                text: GoogleCalendarEvents.oauthClientId
                onCommitted: value => GoogleCalendarEvents.setOauthClientConfig(value, GoogleCalendarEvents.oauthClientSecret)
            }
            Field {
                placeholder: Translation.tr("Client secret (optional)")
                secret: true
                text: GoogleCalendarEvents.oauthClientSecret
                onCommitted: value => GoogleCalendarEvents.setOauthClientConfig(GoogleCalendarEvents.oauthClientId, value)
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: 8
            ActionButton {
                visible: !root.connected
                primary: true
                symbol: "link"
                label: GoogleCalendarEvents.oauthInProgress ? Translation.tr("Waiting for the browser...") : Translation.tr("Connect")
                enabled: !GoogleCalendarEvents.oauthInProgress && GoogleCalendarEvents.oauthClientId.trim() !== ""
                downAction: () => {
                    if (!Config.options.calendar.google.enable) Config.options.calendar.google.enable = true;
                    GoogleCalendarEvents.startOauthFlow();
                }
            }
            ActionButton {
                visible: root.connected
                primary: true
                symbol: "sync"
                label: GoogleCalendarEvents.syncInProgress ? Translation.tr("Syncing...") : Translation.tr("Sync now")
                enabled: !GoogleCalendarEvents.syncInProgress
                downAction: () => GoogleCalendarEvents.syncNow(false)
            }
            ActionButton {
                visible: root.connected
                symbol: "restart_alt"
                label: Translation.tr("Full resync")
                enabled: !GoogleCalendarEvents.syncInProgress
                downAction: () => GoogleCalendarEvents.syncNow(true)
            }
            ActionButton {
                visible: root.connected
                symbol: "link_off"
                label: Translation.tr("Disconnect")
                downAction: () => GoogleCalendarEvents.clearOauthTokens()
            }
        }

        // Calendars to show
        StyledListView {
            id: calendarList
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: GoogleCalendarEvents.availableCalendars.length > 0
            clip: true
            spacing: 2
            model: ScriptModel { values: GoogleCalendarEvents.availableCalendars }

            delegate: RippleButton {
                id: calendarRow
                required property var modelData
                readonly property bool selected: GoogleCalendarEvents.isCalendarSelected(modelData.id)
                readonly property bool writable: GoogleCalendarEvents.calendarIsWritable(modelData.id)
                width: calendarList.width
                implicitHeight: 30
                buttonRadius: Appearance.rounding.small
                colBackground: "transparent"
                colBackgroundHover: Qt.rgba(1, 1, 1, 0.12)
                downAction: () => GoogleCalendarEvents.toggleCalendarSelection(modelData.id, !calendarRow.selected)
                contentItem: RowLayout {
                    spacing: 8
                    MaterialSymbol {
                        text: calendarRow.selected ? "check_circle" : "radio_button_unchecked"
                        iconSize: 18
                        fill: calendarRow.selected ? 1 : 0
                        color: calendarRow.selected ? Appearance.colors.colSecondary : Appearance.colors.colSubtext
                    }
                    Rectangle {
                        implicitWidth: 10
                        implicitHeight: 10
                        radius: 5
                        color: calendarRow.modelData.backgroundColor || Appearance.colors.colSecondary
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: `${calendarRow.modelData.name}${calendarRow.modelData.primary ? ` (${Translation.tr("primary")})` : ""}${calendarRow.writable ? "" : ` · ${Translation.tr("read-only")}`}`
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.fillHeight: !calendarList.visible
            visible: !calendarList.visible
            wrapMode: Text.WordWrap
            verticalAlignment: Text.AlignTop
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            text: root.connected ? Translation.tr("No calendars loaded yet: press Sync now.")
                : Translation.tr("In Google Cloud Console: create a project, enable the Google Calendar API, and create an OAuth client of type \"Desktop app\". Paste its client ID (and secret) above, then Connect: sign-in happens in your browser.")
        }
    }
}
