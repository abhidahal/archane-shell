pragma Singleton
pragma ComponentBehavior: Bound

import qs.services
import qs.modules.common

import Quickshell
import QtQuick

/**
 * archane: alarms at a time of day (ported from the previous archane shell).
 * Stored in Persistent.states.timer.alarms as
 *   { id, label, hour, minute, enabled, lastFiredKey }
 * Checked every 10 s; an alarm fires once per day (lastFiredKey), with a
 * critical notification (stays until dismissed) and the alarm sound. An alarm
 * missed while suspended still fires if the machine wakes within 2 minutes.
 * Edited in the Alarms tab of the timer widget (AlarmList.qml).
 */
Singleton {
    id: root

    property list<var> alarms: Persistent.states.timer.alarms

    function addAlarm(label, hour, minute) {
        const arr = root.alarms.slice();
        arr.push({
            id: Date.now().toString(),
            label: label,
            hour: parseInt(hour),
            minute: parseInt(minute),
            enabled: true,
            lastFiredKey: ""
        });
        Persistent.states.timer.alarms = arr;
    }

    function removeAlarm(alarmId) {
        Persistent.states.timer.alarms = root.alarms.filter(a => a.id !== alarmId);
    }

    function toggleAlarm(alarmId) {
        Persistent.states.timer.alarms = root.alarms.map(a =>
            a.id === alarmId ? Object.assign({}, a, { enabled: !a.enabled }) : a);
    }

    function updateAlarm(alarmId, label, hour, minute) {
        Persistent.states.timer.alarms = root.alarms.map(a =>
            a.id === alarmId
                ? Object.assign({}, a, { label: label, hour: parseInt(hour), minute: parseInt(minute), lastFiredKey: "" })
                : a);
    }

    function formatTime(hour, minute) {
        const d = new Date();
        d.setHours(hour, minute, 0, 0);
        return Qt.locale().toString(d, Config.options?.time.format ?? "hh:mm");
    }

    function checkAlarms() {
        const now = new Date();
        const dayKey = `${now.getFullYear()}-${now.getMonth()}-${now.getDate()}`;
        const nowMin = now.getHours() * 60 + now.getMinutes();

        let anyFired = false;
        const updated = root.alarms.map(a => {
            const late = nowMin - (a.hour * 60 + a.minute); // 0..2 min: due now (or just missed)
            const key = `${dayKey}T${a.hour}:${a.minute}`;
            if (!a.enabled || late < 0 || late > 2 || a.lastFiredKey === key) return a;
            Quickshell.execDetached(["notify-send", "-a", "Shell", "-u", "critical", "-i", "alarm-symbolic",
                a.label || Translation.tr("Alarm"), root.formatTime(a.hour, a.minute)]);
            Audio.playSystemSound("alarm-clock-elapsed");
            anyFired = true;
            return Object.assign({}, a, { lastFiredKey: key });
        });

        if (anyFired)
            Persistent.states.timer.alarms = updated;
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.checkAlarms()
    }
}
