import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

// archane: Alarms tab of the timer widget (notch Tools page), next to
// Pomodoro, Stopwatch and Countdown. Ported from the previous archane shell;
// firing and storage live in services/AlarmService.qml.
Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    // True when format uses uppercase H (e.g. "HH:mm"), false for 12-hour (e.g. "h:mm AP")
    readonly property bool is24Hour: (Config.options?.time.format ?? "hh:mm").includes("H")

    property bool showForm: false
    property string editingId: ""
    property bool formIsPm: false  // only relevant in 12h mode

    function formatAlarmTime(hour, minute) {
        return AlarmService.formatTime(hour, minute);
    }

    function openAddForm() {
        editingId = "";
        if (root.is24Hour) {
            hourBox.value = 7;
        } else {
            hourBox.value = 7;
            root.formIsPm = false;
        }
        minuteBox.value = 0;
        labelInput.text = "";
        showForm = true;
    }

    function openEditForm(alarm) {
        editingId = alarm.id;
        if (root.is24Hour) {
            hourBox.value = alarm.hour;
        } else {
            root.formIsPm = alarm.hour >= 12;
            hourBox.value = alarm.hour % 12 || 12;
        }
        minuteBox.value = alarm.minute;
        labelInput.text = alarm.label;
        showForm = true;
    }

    function submitForm() {
        let finalHour;
        if (root.is24Hour) {
            finalHour = hourBox.value;
        } else {
            const h = hourBox.value;
            if (root.formIsPm)
                finalHour = h === 12 ? 12 : h + 12;
            else
                finalHour = h === 12 ? 0 : h;
        }

        if (editingId !== "")
            AlarmService.updateAlarm(editingId, labelInput.text, finalHour, minuteBox.value);
        else
            AlarmService.addAlarm(labelInput.text, finalHour, minuteBox.value);
        showForm = false;
    }

    ColumnLayout {
        anchors {
            fill: parent
            topMargin: 8
            leftMargin: 16
            rightMargin: 16
            bottomMargin: 6
        }
        spacing: 8

        // Add / edit form
        Rectangle {
            visible: root.showForm
            Layout.fillWidth: true
            implicitHeight: formColumn.implicitHeight + 24
            color: Appearance.colors.colLayer2
            radius: Appearance.rounding.normal

            ColumnLayout {
                id: formColumn
                anchors {
                    fill: parent
                    margins: 12
                }
                spacing: 8

                StyledText {
                    text: root.editingId !== "" ? Translation.tr("Edit Alarm") : Translation.tr("New Alarm")
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colSubtext
                }

                // Time picker row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    StyledSpinBox {
                        id: hourBox
                        from: root.is24Hour ? 0 : 1
                        to: root.is24Hour ? 23 : 12
                        value: 7
                        implicitWidth: 95
                    }

                    StyledText {
                        text: ":"
                        font.pixelSize: 22
                        font.family: Appearance.font.family.numbers
                    }

                    StyledSpinBox {
                        id: minuteBox
                        from: 0
                        to: 59
                        value: 0
                        implicitWidth: 95
                    }

                    // AM/PM toggle - only shown in 12-hour mode
                    RippleButton {
                        visible: !root.is24Hour
                        implicitWidth: 46
                        implicitHeight: 35
                        buttonRadius: Appearance.rounding.small
                        colBackground: root.formIsPm ? Appearance.colors.colSecondaryContainer : Appearance.colors.colLayer1
                        colBackgroundHover: root.formIsPm ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colLayer1Hover
                        colRipple: root.formIsPm ? Appearance.colors.colSecondaryContainerActive : Appearance.colors.colLayer1Active
                        onClicked: root.formIsPm = !root.formIsPm
                        contentItem: StyledText {
                            horizontalAlignment: Text.AlignHCenter
                            text: root.formIsPm ? Translation.tr("PM") : Translation.tr("AM")
                            color: root.formIsPm ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer1
                            font.pixelSize: Appearance.font.pixelSize.small
                        }
                    }
                }

                // Label input
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 35
                    color: Appearance.colors.colLayer1
                    radius: Appearance.rounding.small

                    StyledText {
                        anchors {
                            left: parent.left
                            leftMargin: 10
                            verticalCenter: parent.verticalCenter
                        }
                        visible: labelInput.text.length === 0
                        text: Translation.tr("Label (optional)")
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.small
                    }

                    StyledTextInput {
                        id: labelInput
                        anchors {
                            left: parent.left
                            right: parent.right
                            leftMargin: 10
                            rightMargin: 10
                            verticalCenter: parent.verticalCenter
                        }
                        font.pixelSize: Appearance.font.pixelSize.small
                        Keys.onReturnPressed: root.submitForm()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    RippleButton {
                        Layout.fillWidth: true
                        implicitHeight: 32
                        colBackground: Appearance.colors.colLayer1
                        colBackgroundHover: Appearance.colors.colLayer1Hover
                        colRipple: Appearance.colors.colLayer1Active
                        onClicked: root.showForm = false
                        contentItem: StyledText {
                            horizontalAlignment: Text.AlignHCenter
                            text: Translation.tr("Cancel")
                            font.pixelSize: Appearance.font.pixelSize.small
                        }
                    }

                    RippleButton {
                        Layout.fillWidth: true
                        implicitHeight: 32
                        colBackground: Appearance.colors.colPrimary
                        colBackgroundHover: Appearance.colors.colPrimaryHover
                        colRipple: Appearance.colors.colPrimaryActive
                        onClicked: root.submitForm()
                        contentItem: StyledText {
                            horizontalAlignment: Text.AlignHCenter
                            color: Appearance.colors.colOnPrimary
                            text: root.editingId !== "" ? Translation.tr("Update") : Translation.tr("Add")
                            font.pixelSize: Appearance.font.pixelSize.small
                        }
                    }
                }
            }
        }

        // Empty state
        Item {
            visible: AlarmService.alarms.length === 0 && !root.showForm
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 6

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: "alarm"
                    iconSize: 36
                    color: Appearance.colors.colSubtext
                    opacity: 0.5
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Translation.tr("No alarms")
                    color: Appearance.colors.colSubtext
                    font.pixelSize: Appearance.font.pixelSize.small
                }
            }
        }

        // Alarm list
        StyledListView {
            id: alarmList
            visible: AlarmService.alarms.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 4
            clip: true

            model: ScriptModel {
                values: AlarmService.alarms
            }

            delegate: Rectangle {
                id: alarmItem
                required property int index
                required property var modelData

                width: alarmList.width
                implicitHeight: alarmRow.implicitHeight + 16
                color: Appearance.colors.colLayer2
                radius: Appearance.rounding.small
                opacity: alarmItem.modelData.enabled ? 1.0 : 0.55

                Behavior on opacity {
                    NumberAnimation {
                        duration: Appearance.animation.elementMoveFast.duration
                        easing.type: Appearance.animation.elementMoveFast.type
                    }
                }

                RowLayout {
                    id: alarmRow
                    anchors {
                        fill: parent
                        leftMargin: 12
                        rightMargin: 6
                        topMargin: 8
                        bottomMargin: 8
                    }
                    spacing: 4

                    ColumnLayout {
                        spacing: 1

                        StyledText {
                            text: root.formatAlarmTime(alarmItem.modelData.hour, alarmItem.modelData.minute)
                            font.pixelSize: 22
                            font.family: Appearance.font.family.numbers
                        }

                        StyledText {
                            visible: alarmItem.modelData.label && alarmItem.modelData.label.length > 0
                            text: alarmItem.modelData.label || ""
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colSubtext
                        }
                    }

                    Item { Layout.fillWidth: true }

                    RippleButton {
                        implicitWidth: 30
                        implicitHeight: 30
                        buttonRadius: Appearance.rounding.full
                        colBackground: "transparent"
                        colBackgroundHover: Appearance.colors.colLayer2Hover
                        colRipple: Appearance.colors.colLayer2Active
                        onClicked: root.openEditForm(alarmItem.modelData)
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "edit"
                            iconSize: 16
                            color: Appearance.colors.colSubtext
                        }
                    }

                    StyledSwitch {
                        scale: 0.7
                        checked: alarmItem.modelData.enabled
                        onToggled: AlarmService.toggleAlarm(alarmItem.modelData.id)
                    }

                    RippleButton {
                        implicitWidth: 30
                        implicitHeight: 30
                        buttonRadius: Appearance.rounding.full
                        colBackground: "transparent"
                        colBackgroundHover: Appearance.colors.colErrorContainer
                        colRipple: Appearance.colors.colErrorContainerActive
                        onClicked: AlarmService.removeAlarm(alarmItem.modelData.id)
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "delete"
                            iconSize: 16
                            color: Appearance.colors.colSubtext
                        }
                    }
                }
            }
        }

        // Add alarm button
        RippleButton {
            visible: !root.showForm
            Layout.fillWidth: true
            implicitHeight: 35
            buttonRadius: Appearance.rounding.small
            colBackground: Appearance.colors.colPrimary
            colBackgroundHover: Appearance.colors.colPrimaryHover
            colRipple: Appearance.colors.colPrimaryActive
            onClicked: root.openAddForm()

            contentItem: RowLayout {
                anchors.centerIn: parent
                spacing: 4

                MaterialSymbol {
                    text: "add"
                    iconSize: 16
                    color: Appearance.colors.colOnPrimary
                }

                StyledText {
                    text: Translation.tr("Add Alarm")
                    color: Appearance.colors.colOnPrimary
                    font.pixelSize: Appearance.font.pixelSize.small
                }
            }
        }
    }
}
