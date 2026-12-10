pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property var filePath: Directories.calendarEventsPath
    property var localEventsByDate: ({})
    property var eventsByDate: ({})
    readonly property bool usingGoogle: Config.options.calendar.google.enable && GoogleCalendarEvents.providerReady
    readonly property bool hasWritableGoogleCalendar: usingGoogle && GoogleCalendarEvents.writableSelectedCalendars().length > 0

    function sortEventsByTime(events) {
        const list = Array.isArray(events) ? events.slice(0) : []
        list.sort(function(a, b) {
            const aAll = !a || a.isAllDay !== false
            const bAll = !b || b.isAllDay !== false
            if (aAll && !bAll)
                return -1
            if (!aAll && bAll)
                return 1
            const aTs = Number(a && a.startTimestamp) || 0
            const bTs = Number(b && b.startTimestamp) || 0
            return aTs - bTs
        })
        return list
    }

    // Coalesce reactive rebuilds. The startup cascade (cache loaded + provider ready + events changed)
    // fires several signals back-to-back, each of which would otherwise run a full O(dates) merge on
    // the GUI thread. Restarting a 0ms timer collapses a burst into a single rebuild on the next tick.
    // User mutations (add/update/delete) still call updateVisibleEvents() directly for instant feedback.
    function scheduleRebuild() {
        rebuildTimer.restart()
    }

    Timer {
        id: rebuildTimer
        interval: 0
        repeat: false
        onTriggered: root.updateVisibleEvents()
    }

    function updateVisibleEvents() {
        const localMap = root.localEventsByDate || {}
        const googleEnabled = Config.options.calendar.google.enable && Config.options.calendar.google.showEvents
        const googleMap = googleEnabled ? (GoogleCalendarEvents.eventsByDate || {}) : {}
        const hasGoogleData = Object.keys(googleMap).length > 0

        if (!hasGoogleData) {
            const localOnly = {}
            Object.keys(localMap).forEach(function(dateKey) {
                localOnly[dateKey] = sortEventsByTime(localMap[dateKey])
            })
            root.eventsByDate = localOnly
            return
        }

        const merged = {}

        Object.keys(googleMap).forEach(function(dateKey) {
            merged[dateKey] = (googleMap[dateKey] || []).slice(0)
        })
        Object.keys(localMap).forEach(function(dateKey) {
            const existing = merged[dateKey] || []
            merged[dateKey] = existing.concat(localMap[dateKey] || [])
        })
        Object.keys(merged).forEach(function(dateKey) {
            merged[dateKey] = sortEventsByTime(merged[dateKey])
        })
        root.eventsByDate = merged
    }

    function persist() {
        const payload = {
            "version": 1,
            "events": root.localEventsByDate,
        }
        calendarEventsFileView.setText(JSON.stringify(payload))
    }

    function generateEventId() {
        return `${Date.now()}-${Math.floor(Math.random() * 1000000)}`
    }

    function isValidDateKey(dateKey) {
        return /^\d{4}-\d{2}-\d{2}$/.test(String(dateKey || ""))
    }

    function normalizeEvent(event, index) {
        const safeEvent = event || {}
        const title = String(safeEvent.title || "").trim()

        return {
            "id": typeof safeEvent.id === "string" && safeEvent.id.length > 0 ? safeEvent.id : generateEventId(),
            "title": title.length > 0 ? title : `Event ${index + 1}`,
            "projectId": typeof safeEvent.projectId === "string" ? safeEvent.projectId : "",
            "createdAt": Number(safeEvent.createdAt) > 0 ? Number(safeEvent.createdAt) : Date.now(),
            "source": "local",
            "isAllDay": true,
            "startTime": "",
            "endTime": "",
            "startTimestamp": 0,
        }
    }

    function normalizeEventsMap(value) {
        const source = value && typeof value === "object" ? value : {}
        const normalized = {}

        Object.keys(source).forEach(function(dateKey) {
            if (!isValidDateKey(dateKey))
                return

            const entryList = Array.isArray(source[dateKey]) ? source[dateKey] : []
            const normalizedList = entryList
                .map(function(entry, index) {
                    return normalizeEvent(entry, index)
                })
                .filter(function(entry) {
                    return entry.title.length > 0
                })

            if (normalizedList.length > 0)
                normalized[dateKey] = normalizedList
        })

        return normalized
    }

    function eventsForDate(dateKey) {
        if (!isValidDateKey(dateKey))
            return []

        return root.eventsByDate[dateKey] || []
    }

    function hasEvents(dateKey) {
        return eventsForDate(dateKey).length > 0
    }

    function addEvent(dateKey, title, projectId = "", calendarIdOverride = "", target = "auto") {
        if (!isValidDateKey(dateKey))
            return null

        const trimmedTitle = String(title || "").trim()
        if (trimmedTitle.length === 0)
            return null

        const wantsGoogle = target === "google"
            || (target === "auto" && root.usingGoogle && String(calendarIdOverride || "").trim().length > 0)
        const useGoogle = wantsGoogle && root.usingGoogle && GoogleCalendarEvents.calendarIsWritable(calendarIdOverride || GoogleCalendarEvents.writeCalendarId())

        if (useGoogle)
            return GoogleCalendarEvents.addEvent(dateKey, trimmedTitle, projectId, calendarIdOverride)

        const newEvent = {
            "id": generateEventId(),
            "title": trimmedTitle,
            "projectId": typeof projectId === "string" ? projectId : "",
            "createdAt": Date.now(),
            "source": "local",
            "isAllDay": true,
            "startTime": "",
            "endTime": "",
            "startTimestamp": 0,
        }

        const nextMap = Object.assign({}, root.localEventsByDate)
        const dateEvents = (nextMap[dateKey] || []).slice(0)
        dateEvents.push(newEvent)
        nextMap[dateKey] = dateEvents

        root.localEventsByDate = nextMap
        updateVisibleEvents()
        persist()

        return newEvent
    }

    function updateEvent(dateKey, eventId, title, projectId = "", calendarIdOverride = "") {
        if (!isValidDateKey(dateKey) || typeof eventId !== "string" || eventId.length === 0)
            return false

        const trimmedTitle = String(title || "").trim()
        if (trimmedTitle.length === 0)
            return false

        const isGoogleEvent = eventId.startsWith("google:")
        if (isGoogleEvent) {
            const googleEventId = eventId.slice("google:".length)
            GoogleCalendarEvents.updateEvent(dateKey, googleEventId, trimmedTitle, projectId, calendarIdOverride)
            return true
        }

        const currentEvents = root.localEventsByDate[dateKey] || []
        const index = currentEvents.findIndex(function(eventItem) {
            return eventItem.id === eventId
        })
        if (index < 0)
            return false

        const nextMap = Object.assign({}, root.localEventsByDate)
        const nextList = currentEvents.slice(0)
        const previous = nextList[index]
        nextList[index] = {
            "id": previous.id,
            "title": trimmedTitle,
            "projectId": typeof projectId === "string" ? projectId : "",
            "createdAt": previous.createdAt,
            "source": "local",
            "isAllDay": true,
            "startTime": "",
            "endTime": "",
            "startTimestamp": 0,
        }
        nextMap[dateKey] = nextList

        root.localEventsByDate = nextMap
        updateVisibleEvents()
        persist()
        return true
    }

    function deleteEvent(dateKey, eventId) {
        if (!isValidDateKey(dateKey) || typeof eventId !== "string" || eventId.length === 0)
            return

        const isGoogleEvent = eventId.startsWith("google:")
        if (isGoogleEvent) {
            const googleEventId = eventId.slice("google:".length)
            GoogleCalendarEvents.deleteEvent(googleEventId)
            return
        }

        const currentEvents = root.localEventsByDate[dateKey] || []
        const index = currentEvents.findIndex(function(eventItem) {
            return eventItem.id === eventId
        })

        if (index < 0)
            return

        const nextMap = Object.assign({}, root.localEventsByDate)
        const nextList = currentEvents.slice(0)
        nextList.splice(index, 1)

        if (nextList.length > 0)
            nextMap[dateKey] = nextList
        else
            delete nextMap[dateKey]

        root.localEventsByDate = nextMap
        updateVisibleEvents()
        persist()
    }

    function refresh() {
        calendarEventsFileView.reload()
    }

    // Defer the initial load off the first-paint path; pair with GoogleCalendarEvents' deferred
    // hydration so a large calendar cache never blocks the shell at launch.
    Component.onCompleted: Qt.callLater(refresh)

    FileView {
        id: calendarEventsFileView
        path: Qt.resolvedUrl(root.filePath)

        onLoaded: {
            const fileContents = calendarEventsFileView.text()
            let parsedFile = {}

            try {
                parsedFile = JSON.parse(fileContents)
            } catch (error) {
                parsedFile = {}
            }

            if (Array.isArray(parsedFile)) {
                root.localEventsByDate = normalizeEventsMap({})
            } else {
                root.localEventsByDate = normalizeEventsMap(parsedFile.events || parsedFile.items || parsedFile.list || parsedFile)
            }

            root.scheduleRebuild()
            console.log("[Calendar Events] File loaded")
        }

        onLoadFailed: (error) => {
            if (error == FileViewError.FileNotFound) {
                console.log("[Calendar Events] File not found, creating new file.")
                root.localEventsByDate = ({})
                root.updateVisibleEvents()
                persist()
            } else {
                console.log("[Calendar Events] Error loading file: " + error)
            }
        }
    }

    onUsingGoogleChanged: scheduleRebuild()

    Connections {
        target: GoogleCalendarEvents
        function onEventsByDateChanged() {
            root.scheduleRebuild()
        }
        function onProviderReadyChanged() {
            root.scheduleRebuild()
        }
        function onCacheLoadedChanged() {
            root.scheduleRebuild()
        }
    }

    Connections {
        target: Config.options.calendar.google
        function onEnableChanged() {
            root.scheduleRebuild()
        }
        function onShowEventsChanged() {
            root.scheduleRebuild()
        }
    }
}
