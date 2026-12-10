pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.utils
import Quickshell
import Quickshell.Io
import QtQuick

// archane: Google Calendar sync (ported from the previous archane shell).
// OAuth "Desktop app" client of your own (Settings → Services → Google Calendar),
// tokens in the system keyring (KeyringStorage, "googleCalendar"), event cache in
// ~/.local/state/quickshell/user/google_calendar_state.json. CalendarEvents.qml
// merges these with local events for the notch Home calendar.
// New vs the old shell: todo projects are optional (the new Todo has none), and a
// sign-in saved by the old shell (keyring application "archane") is imported once.
Singleton {
    id: root

    property string filePath: Directories.googleCalendarStatePath
    property var eventsByDate: ({})
    property var syncTokensByCalendar: ({})
    property var calendarMetadataById: ({})

    property string oauthClientId: ""
    property string oauthClientSecret: ""
    property string refreshToken: ""
    property string accessToken: ""
    property double accessTokenExpiresAt: 0

    property bool oauthInProgress: false
    property bool tokenRefreshing: false
    property bool syncInProgress: false
    property bool cacheLoaded: false
    property var availableCalendars: []

    property string statusMessage: ""
    property string lastError: ""
    property bool initialTodayNotificationSent: false

    property var pendingTokenCallbacks: []
    property bool pendingCredentialWrite: false

    readonly property string oauthScriptPath: Quickshell.shellPath("services/gCalendar/oauth_desktop.py")
    readonly property bool enabled: Config.options.calendar.google.enable
    readonly property string legacyCalendarId: String(Config.options.calendar.google.calendarId || "primary")
    readonly property string preferredCreateCalendarId: String(Config.options.calendar.google.createCalendarId || "").trim()
    readonly property string notificationIconPath: Quickshell.shellPath("assets/icons/fluent/google-calendar.svg")
    readonly property string selectedCalendarIdsHash: JSON.stringify(normalizedSelectedCalendarIds(Config.options.calendar.google.selectedCalendarIds))
    readonly property bool credentialsConfigured: oauthClientId.trim().length > 0
    readonly property bool providerReady: enabled && credentialsConfigured && refreshToken.trim().length > 0

    function load() {
        // Dummy initializer used by imports
    }

    function normalizedSelectedCalendarIds(value) {
        let source = []
        if (Array.isArray(value)) {
            source = value
        } else if (value && typeof value.length === "number") {
            source = []
            for (let i = 0; i < value.length; i++)
                source.push(value[i])
        }
        const unique = []
        const seen = {}

        source.forEach(function(entry) {
            const id = String(entry || "").trim()
            if (id.length === 0 || seen[id])
                return

            seen[id] = true
            unique.push(id)
        })

        return unique
    }

    function selectedCalendarIds() {
        const explicitList = normalizedSelectedCalendarIds(Config.options.calendar.google.selectedCalendarIds)
        if (explicitList.length > 0)
            return explicitList

        // Once the user has made a choice, an empty list is a deliberate "nothing selected".
        if (Config.options.calendar.google.selectionInitialized)
            return []

        const fallbackId = root.legacyCalendarId.trim().length > 0 ? root.legacyCalendarId.trim() : "primary"
        return [fallbackId]
    }

    function selectedCalendarSet() {
        const lookup = {}
        selectedCalendarIds().forEach(function(id) {
            lookup[id] = true
        })
        return lookup
    }

    function writeCalendarId() {
        if (preferredCreateCalendarId.length > 0
            && isCalendarSelected(preferredCreateCalendarId)
            && calendarIsWritable(preferredCreateCalendarId)) {
            return preferredCreateCalendarId
        }

        const selected = selectedCalendarIds()
        const writableSelected = selected.find(function(calendarId) {
            return calendarIsWritable(calendarId)
        })
        if (writableSelected)
            return writableSelected
        if (selected.length > 0)
            return selected[0]
        return root.legacyCalendarId.trim().length > 0 ? root.legacyCalendarId.trim() : "primary"
    }

    function calendarAccessRole(calendarId) {
        const id = String(calendarId || "").trim()
        if (id.length === 0)
            return ""
        const metadata = root.calendarMetadataById[id] || {}
        return String(metadata.accessRole || "").trim().toLowerCase()
    }

    function calendarIsWritable(calendarId) {
        const role = calendarAccessRole(calendarId)
        return role === "owner" || role === "writer"
    }

    function setSelectedCalendarIds(nextIds) {
        const normalized = normalizedSelectedCalendarIds(nextIds)
        const current = normalizedSelectedCalendarIds(Config.options.calendar.google.selectedCalendarIds)
        const hasChanged = JSON.stringify(normalized) !== JSON.stringify(current)

        Config.options.calendar.google.selectionInitialized = true
        if (!hasChanged)
            return

        Config.options.calendar.google.selectedCalendarIds = normalized
        if (normalized.length > 0)
            Config.options.calendar.google.calendarId = normalized[0]
    }

    function isCalendarSelected(calendarId) {
        return selectedCalendarSet()[String(calendarId || "").trim()] === true
    }

    function toggleCalendarSelection(calendarId, selected) {
        const id = String(calendarId || "").trim()
        if (id.length === 0)
            return

        const current = normalizedSelectedCalendarIds(Config.options.calendar.google.selectedCalendarIds)
        const next = current.filter(function(entry) {
            return entry !== id
        })

        if (selected)
            next.push(id)

        setSelectedCalendarIds(next)
    }

    function setPreferredCreateCalendarId(calendarId) {
        const id = String(calendarId || "").trim()
        Config.options.calendar.google.createCalendarId = id
    }

    function writableSelectedCalendars() {
        const selectedSet = selectedCalendarSet()
        return root.availableCalendars.filter(function(entry) {
            return selectedSet[entry.id] && calendarIsWritable(entry.id)
        })
    }

    function persistState() {
        const payload = {
            "version": 1,
            "selectedCalendarIds": selectedCalendarIds(),
            "syncTokens": root.syncTokensByCalendar,
            "events": root.eventsByDate,
            "updatedAt": Date.now(),
        }
        googleCalendarStateFileView.setText(JSON.stringify(payload))
    }

    function saveCredentials() {
        if (!KeyringStorage.loaded) {
            root.pendingCredentialWrite = true
            KeyringStorage.fetchKeyringData()
            return
        }

        root.pendingCredentialWrite = false
        KeyringStorage.setNestedField(["googleCalendar"], {
            "clientId": root.oauthClientId,
            "clientSecret": root.oauthClientSecret,
            "refreshToken": root.refreshToken,
            "accessToken": root.accessToken,
            "accessTokenExpiresAt": root.accessTokenExpiresAt,
        })
    }

    function loadCredentialsIfPossible() {
        if (!KeyringStorage.loaded) {
            KeyringStorage.fetchKeyringData()
            return
        }

        if (root.pendingCredentialWrite) {
            saveCredentials()
            return
        }

        const sourceRoot = KeyringStorage.keyringData && typeof KeyringStorage.keyringData === "object"
            ? KeyringStorage.keyringData
            : {}
        const source = sourceRoot.googleCalendar && typeof sourceRoot.googleCalendar === "object"
            ? sourceRoot.googleCalendar
            : {}
        root.oauthClientId = typeof source.clientId === "string" ? source.clientId : ""
        root.oauthClientSecret = typeof source.clientSecret === "string" ? source.clientSecret : ""
        root.refreshToken = typeof source.refreshToken === "string" ? source.refreshToken : ""
        root.accessToken = typeof source.accessToken === "string" ? source.accessToken : ""
        root.accessTokenExpiresAt = Number(source.accessTokenExpiresAt) || 0

        if (root.oauthClientId.length === 0 && !root.legacyImportTried) {
            root.legacyImportTried = true
            legacyKeyringLookup.running = true
        }
    }

    // archane: one-time import of the old shell's sign-in (keyring application "archane")
    property bool legacyImportTried: false
    Process {
        id: legacyKeyringLookup
        command: ["secret-tool", "lookup", "application", "archane"]
        stdout: StdioCollector {
            onStreamFinished: {
                let legacy = null
                try { legacy = JSON.parse(text).googleCalendar } catch (e) { return }
                if (!legacy || typeof legacy.clientId !== "string" || legacy.clientId.length === 0) return
                if (root.oauthClientId.length > 0) return // set meanwhile
                root.oauthClientId = legacy.clientId
                root.oauthClientSecret = typeof legacy.clientSecret === "string" ? legacy.clientSecret : ""
                root.refreshToken = typeof legacy.refreshToken === "string" ? legacy.refreshToken : ""
                root.accessToken = typeof legacy.accessToken === "string" ? legacy.accessToken : ""
                root.accessTokenExpiresAt = Number(legacy.accessTokenExpiresAt) || 0
                root.saveCredentials()
                console.log("[GoogleCalendarEvents] Imported the Google sign-in from the previous archane shell")
            }
        }
    }

    function setOauthClientConfig(clientId, clientSecret = "") {
        const nextClientId = String(clientId || "").trim()
        const nextClientSecret = String(clientSecret || "").trim()
        const hasChanged = nextClientId !== root.oauthClientId || nextClientSecret !== root.oauthClientSecret

        if (!hasChanged)
            return

        root.oauthClientId = nextClientId
        root.oauthClientSecret = nextClientSecret
        saveCredentials()
    }

    function clearOauthTokens() {
        root.refreshToken = ""
        root.accessToken = ""
        root.accessTokenExpiresAt = 0
        root.syncTokensByCalendar = ({})
        root.eventsByDate = ({})
        root.availableCalendars = []
        root.calendarMetadataById = ({})
        saveCredentials()
        persistState()
    }

    function projectNameForId(projectId) {
        if (!projectId || String(projectId).length === 0)
            return ""

        const project = (Todo.projects ?? []).find(function(item) {
            return item.id === projectId
        })
        return project ? project.name : ""
    }

    function projectIdByName(projectName) {
        const safeName = String(projectName || "").trim().toLowerCase()
        if (safeName.length === 0)
            return ""

        const project = (Todo.projects ?? []).find(function(item) {
            return String(item.name || "").trim().toLowerCase() === safeName
        })
        return project ? project.id : ""
    }

    function parseGoogleSummary(summary, extendedPrivate) {
        const fullSummary = String(summary || "").trim()
        const safeExtended = extendedPrivate && typeof extendedPrivate === "object" ? extendedPrivate : {}
        const explicitProjectId = typeof safeExtended.iiProjectId === "string" ? safeExtended.iiProjectId : ""
        const explicitProjectName = typeof safeExtended.iiProjectName === "string" ? safeExtended.iiProjectName : ""

        if (explicitProjectId.length > 0) {
            return {
                "title": fullSummary,
                "projectId": explicitProjectId,
            }
        }

        const matchedProjectId = projectIdByName(explicitProjectName)
        if (matchedProjectId.length > 0) {
            return {
                "title": fullSummary,
                "projectId": matchedProjectId,
            }
        }

        const suffixMatch = fullSummary.match(/^(.*)\s-\s([^\-].+)$/)
        if (!suffixMatch)
            return {
                "title": fullSummary,
                "projectId": "",
            }

        const candidateTitle = String(suffixMatch[1] || "").trim()
        const candidateProject = String(suffixMatch[2] || "").trim()
        const suffixProjectId = projectIdByName(candidateProject)
        if (suffixProjectId.length === 0) {
            return {
                "title": fullSummary,
                "projectId": "",
            }
        }

        return {
            "title": candidateTitle.length > 0 ? candidateTitle : fullSummary,
            "projectId": suffixProjectId,
        }
    }

    function pad2(value) {
        return String(value).padStart(2, "0")
    }

    function toDateKey(dateObject) {
        return `${dateObject.getFullYear()}-${pad2(dateObject.getMonth() + 1)}-${pad2(dateObject.getDate())}`
    }

    function nextDateKey(dateKey) {
        const parts = String(dateKey || "").split("-")
        if (parts.length !== 3)
            return ""

        const year = Number(parts[0])
        const month = Number(parts[1])
        const day = Number(parts[2])
        if (!Number.isFinite(year) || !Number.isFinite(month) || !Number.isFinite(day))
            return ""

        const dateObject = new Date(year, month - 1, day)
        dateObject.setDate(dateObject.getDate() + 1)
        return toDateKey(dateObject)
    }

    function eventDateKeyFromGoogleItem(item) {
        if (!item || typeof item !== "object")
            return ""

        if (item.start && typeof item.start.date === "string" && item.start.date.length >= 10)
            return item.start.date.slice(0, 10)

        if (item.start && typeof item.start.dateTime === "string" && item.start.dateTime.length > 0) {
            const parsed = new Date(item.start.dateTime)
            if (!Number.isNaN(parsed.getTime()))
                return toDateKey(parsed)
        }

        return ""
    }

    function cloneEventsMap(source) {
        const input = source && typeof source === "object" ? source : {}
        const clone = {}

        Object.keys(input).forEach(function(dateKey) {
            clone[dateKey] = Array.isArray(input[dateKey]) ? input[dateKey].slice(0) : []
        })

        return clone
    }

    function cloneSyncTokenMap(source) {
        const input = source && typeof source === "object" ? source : {}
        const clone = {}
        Object.keys(input).forEach(function(key) {
            clone[key] = String(input[key] || "")
        })
        return clone
    }

    function filterEventsBySelectedCalendars(targetMap) {
        const allowed = selectedCalendarSet()
        Object.keys(targetMap).forEach(function(dateKey) {
            const currentList = Array.isArray(targetMap[dateKey]) ? targetMap[dateKey] : []
            const filtered = currentList.filter(function(eventItem) {
                if (!eventItem || eventItem.source !== "google")
                    return true
                return allowed[String(eventItem.sourceCalendarId || "")] === true
            })

            if (filtered.length > 0)
                targetMap[dateKey] = filtered
            else
                delete targetMap[dateKey]
        })
    }

    function removeGoogleEventFromMap(targetMap, googleEventKey) {
        if (!googleEventKey || googleEventKey.length === 0)
            return

        Object.keys(targetMap).forEach(function(dateKey) {
            const currentList = Array.isArray(targetMap[dateKey]) ? targetMap[dateKey] : []
            const filtered = currentList.filter(function(eventItem) {
                const fallbackKey = `${String(eventItem.sourceCalendarId || "")}::${String(eventItem.googleEventId || "")}`
                return eventItem.googleEventKey !== googleEventKey
                    && fallbackKey !== googleEventKey
                    && String(eventItem.googleEventId || "") !== googleEventKey
            })

            if (filtered.length > 0)
                targetMap[dateKey] = filtered
            else
                delete targetMap[dateKey]
        })
    }

    readonly property var googleEventColorPalette: ({
        "1":  "#7986cb",
        "2":  "#33b679",
        "3":  "#8e24aa",
        "4":  "#e67c73",
        "5":  "#f6c026",
        "6":  "#f5511d",
        "7":  "#039be5",
        "8":  "#616161",
        "9":  "#3f51b5",
        "10": "#0b8043",
        "11": "#d60000",
    })

    function eventColorFromColorId(colorId) {
        const key = String(colorId || "").trim()
        if (key.length === 0)
            return ""
        return root.googleEventColorPalette[key] || ""
    }

    function applyGoogleItemsToMap(targetMap, calendarId, items) {
        const sourceItems = Array.isArray(items) ? items : []
        const safeCalendarId = String(calendarId || "").trim()
        const calendarMeta = root.calendarMetadataById[safeCalendarId] || {}
        const calendarColor = String(calendarMeta.backgroundColor || calendarMeta.color || "")
        const calendarName = String(calendarMeta.name || safeCalendarId)

        sourceItems.forEach(function(item) {
            const googleEventId = String(item && item.id ? item.id : "")
            if (googleEventId.length === 0)
                return

            const googleEventKey = `${safeCalendarId}::${googleEventId}`

            if (item.status === "cancelled") {
                removeGoogleEventFromMap(targetMap, googleEventKey)
                return
            }

            const dateKey = eventDateKeyFromGoogleItem(item)
            if (dateKey.length === 0)
                return

            removeGoogleEventFromMap(targetMap, googleEventKey)

            const extendedProps = item.extendedProperties && typeof item.extendedProperties === "object"
                ? item.extendedProperties
                : {}
            const parsed = parseGoogleSummary(item.summary || "", extendedProps.private || {})

            const startSection = item.start && typeof item.start === "object" ? item.start : {}
            const endSection = item.end && typeof item.end === "object" ? item.end : {}
            const isAllDay = typeof startSection.date === "string" && startSection.date.length > 0
            let startTimeLabel = ""
            let endTimeLabel = ""
            let startTimestamp = 0
            if (!isAllDay && typeof startSection.dateTime === "string" && startSection.dateTime.length > 0) {
                const startDateObj = new Date(startSection.dateTime)
                if (!Number.isNaN(startDateObj.getTime())) {
                    startTimeLabel = Qt.formatTime(startDateObj, "h:mm AP")
                    startTimestamp = startDateObj.getTime()
                }
            }
            if (!isAllDay && typeof endSection.dateTime === "string" && endSection.dateTime.length > 0) {
                const endDateObj = new Date(endSection.dateTime)
                if (!Number.isNaN(endDateObj.getTime()))
                    endTimeLabel = Qt.formatTime(endDateObj, "h:mm AP")
            }

            const eventColorId = String(item && item.colorId ? item.colorId : "").trim()
            const eventColor = eventColorFromColorId(eventColorId)

            const dateEvents = Array.isArray(targetMap[dateKey]) ? targetMap[dateKey].slice(0) : []
            dateEvents.push({
                "id": `google:${safeCalendarId}:${googleEventId}`,
                "title": parsed.title,
                "projectId": parsed.projectId,
                "createdAt": Date.parse(item.created || item.updated || "") || Date.now(),
                "googleEventId": googleEventId,
                "googleEventKey": googleEventKey,
                // Canonical Google link to this exact event, used to open it
                // in the browser straight from the dashboard agenda.
                "htmlLink": typeof item.htmlLink === "string" ? item.htmlLink : "",
                "source": "google",
                "isGoogle": true,
                "isAllDay": isAllDay,
                "startTime": startTimeLabel,
                "endTime": endTimeLabel,
                "startTimestamp": startTimestamp,
                "sourceCalendarId": safeCalendarId,
                "sourceCalendarName": calendarName,
                "calendarColor": calendarColor,
                "colorId": eventColorId,
                "color": eventColor,
            })
            targetMap[dateKey] = dateEvents
        })
    }

    function requestJson(method, url, body, bearerToken, callback) {
        const xhr = new XMLHttpRequest()
        xhr.open(method, url)
        xhr.setRequestHeader("Accept", "application/json")
        if (bearerToken && String(bearerToken).length > 0)
            xhr.setRequestHeader("Authorization", `Bearer ${bearerToken}`)

        if (body !== null && body !== undefined)
            xhr.setRequestHeader("Content-Type", "application/json")

        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return

            let parsed = null
            if (typeof xhr.responseText === "string" && xhr.responseText.trim().length > 0) {
                try {
                    parsed = JSON.parse(xhr.responseText)
                } catch (error) {
                    parsed = null
                }
            }

            callback(xhr.status, parsed, xhr.responseText)
        }

        if (body !== null && body !== undefined)
            xhr.send(JSON.stringify(body))
        else
            xhr.send()
    }

    function extractApiErrorMessage(parsed, rawText, fallback) {
        const defaultMessage = String(fallback || Translation.tr("Unknown error"))
        const parsedError = parsed && parsed.error && typeof parsed.error === "object" ? parsed.error : null
        const parsedMessage = parsedError && typeof parsedError.message === "string"
            ? parsedError.message.trim()
            : ""
        if (parsedMessage.length > 0)
            return parsedMessage

        const fallbackText = String(rawText || "").trim()
        if (fallbackText.length > 0)
            return fallbackText.slice(0, 220)

        return defaultMessage
    }

    function notifyEventRequestSuccess(title, dateKey) {
        Quickshell.execDetached([
            "notify-send",
            Translation.tr("Google Calendar"),
            Translation.tr("Event created: %1 (%2)").arg(title).arg(dateKey),
            "-i",
            root.notificationIconPath,
            "-a",
            "Google Calendar",
        ])
    }

    function notifyEventUpdateSuccess(title, dateKey) {
        Quickshell.execDetached([
            "notify-send",
            Translation.tr("Google Calendar"),
            Translation.tr("Event updated: %1 (%2)").arg(title).arg(dateKey),
            "-i",
            root.notificationIconPath,
            "-a",
            "Google Calendar",
        ])
    }

    function notifyEventRequestFailure(statusCode, parsed, rawText, fallbackText) {
        const details = extractApiErrorMessage(parsed, rawText, fallbackText)
        Quickshell.execDetached([
            "notify-send",
            Translation.tr("Google Calendar event failed"),
            Translation.tr("Status %1: %2").arg(statusCode).arg(details),
            "-i",
            root.notificationIconPath,
            "-a",
            "Google Calendar",
            "-u",
            "critical",
        ])
    }

    function notifyTodayEventsOnInitialSync(eventsMap) {
        if (!Config.options.calendar.google.notifyTodayOnInitialSync || !Config.options.calendar.google.showEvents)
            return

        if (root.initialTodayNotificationSent)
            return
        root.initialTodayNotificationSent = true

        const now = new Date()
        const todayKey = toDateKey(now)
        const todaysEvents = Array.isArray(eventsMap && eventsMap[todayKey]) ? eventsMap[todayKey] : []
        if (todaysEvents.length === 0)
            return

        const maxPreview = 4
        const lines = todaysEvents.slice(0, maxPreview).map(function(eventItem) {
            const title = String(eventItem && eventItem.title ? eventItem.title : "").trim()
            const calendarLabel = String(eventItem && (eventItem.sourceCalendarName || eventItem.sourceCalendarId) ? (eventItem.sourceCalendarName || eventItem.sourceCalendarId) : "").trim()
            const safeTitle = title.length > 0 ? title : Translation.tr("Untitled event")
            return calendarLabel.length > 0 ? `${safeTitle} (${calendarLabel})` : safeTitle
        })
        const remaining = Math.max(0, todaysEvents.length - maxPreview)
        const suffix = remaining > 0 ? `\n${Translation.tr("...and %1 more").arg(remaining)}` : ""

        Quickshell.execDetached([
            "notify-send",
            Translation.tr("Google Calendar"),
            Translation.tr("Today's events (%1):\n%2%3").arg(todaysEvents.length).arg(lines.join("\n")).arg(suffix),
            "-i",
            root.notificationIconPath,
            "-a",
            "Google Calendar",
        ])
    }

    function flushTokenCallbacks(success, message) {
        const callbacks = Array.isArray(root.pendingTokenCallbacks) ? root.pendingTokenCallbacks.slice(0) : []
        root.pendingTokenCallbacks = []

        callbacks.forEach(function(callback) {
            try {
                callback(success, message)
            } catch (error) {
                console.log("[GoogleCalendarEvents] Token callback failed:", error)
            }
        })
    }

    function ensureAccessToken(callback) {
        if (typeof callback === "function")
            root.pendingTokenCallbacks = root.pendingTokenCallbacks.concat([callback])

        const now = Date.now()
        if (root.accessToken.length > 0 && root.accessTokenExpiresAt - now > 60 * 1000) {
            flushTokenCallbacks(true, "ok")
            return
        }

        if (root.tokenRefreshing)
            return

        if (!root.credentialsConfigured || root.refreshToken.length === 0) {
            flushTokenCallbacks(false, "missing_credentials")
            return
        }

        root.tokenRefreshing = true
        const formParts = [
            `client_id=${encodeURIComponent(root.oauthClientId)}`,
            `refresh_token=${encodeURIComponent(root.refreshToken)}`,
            "grant_type=refresh_token",
        ]

        if (root.oauthClientSecret.length > 0)
            formParts.push(`client_secret=${encodeURIComponent(root.oauthClientSecret)}`)

        const xhr = new XMLHttpRequest()
        xhr.open("POST", "https://oauth2.googleapis.com/token")
        xhr.setRequestHeader("Content-Type", "application/x-www-form-urlencoded")
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return

            root.tokenRefreshing = false

            if (xhr.status < 200 || xhr.status >= 300) {
                root.lastError = `Token refresh failed (${xhr.status})`
                flushTokenCallbacks(false, "token_refresh_failed")
                return
            }

            let parsed = null
            try {
                parsed = JSON.parse(xhr.responseText)
            } catch (error) {
                parsed = null
            }

            const nextAccessToken = String(parsed && parsed.access_token ? parsed.access_token : "")
            const expiresIn = Number(parsed && parsed.expires_in ? parsed.expires_in : 0) || 0
            if (nextAccessToken.length === 0 || expiresIn <= 0) {
                root.lastError = "Token refresh response invalid"
                flushTokenCallbacks(false, "token_refresh_invalid")
                return
            }

            root.accessToken = nextAccessToken
            root.accessTokenExpiresAt = Date.now() + expiresIn * 1000
            saveCredentials()
            flushTokenCallbacks(true, "ok")
        }

        xhr.send(formParts.join("&"))
    }

    function syncNow(forceFullSync = false) {
        if (root.syncInProgress)
            return

        if (!root.providerReady) {
            root.statusMessage = Translation.tr("Google Calendar is not fully configured")
            return
        }

        root.syncInProgress = true
        root.statusMessage = Translation.tr("Syncing Google Calendar...")
        root.lastError = ""

        ensureAccessToken(function(success) {
            if (!success) {
                root.syncInProgress = false
                root.statusMessage = Translation.tr("Failed to refresh token")
                return
            }

            fetchCalendarListWithActiveToken(function() {
                const calendarIds = selectedCalendarIds()
                if (calendarIds.length === 0) {
                    root.eventsByDate = ({})
                    root.syncTokensByCalendar = ({})
                    persistState()
                    root.statusMessage = Translation.tr("No Google calendars selected")
                    root.syncInProgress = false
                    return
                }

                const workingMap = forceFullSync ? ({}) : cloneEventsMap(root.eventsByDate)
                const nextSyncTokens = forceFullSync ? ({}) : cloneSyncTokenMap(root.syncTokensByCalendar)

                syncCalendarsRecursively(calendarIds, 0, workingMap, nextSyncTokens, forceFullSync)
            })
        })
    }

    function syncCalendarsRecursively(calendarIds, index, workingMap, nextSyncTokens, forceFullSync) {
        if (index >= calendarIds.length) {
            root.eventsByDate = workingMap
            root.syncTokensByCalendar = nextSyncTokens
            persistState()
            notifyTodayEventsOnInitialSync(workingMap)
            root.statusMessage = Translation.tr("Google Calendar synced")
            root.syncInProgress = false
            return
        }

        const currentCalendarId = String(calendarIds[index] || "").trim()
        if (currentCalendarId.length === 0) {
            syncCalendarsRecursively(calendarIds, index + 1, workingMap, nextSyncTokens, forceFullSync)
            return
        }

        const startingSyncToken = forceFullSync ? "" : String(nextSyncTokens[currentCalendarId] || "")
        fetchEventsPageForCalendar(currentCalendarId, startingSyncToken, "", workingMap, forceFullSync, function(success, nextToken, errorMessage) {
            if (!success) {
                root.lastError = errorMessage
                root.statusMessage = Translation.tr("Google Calendar sync failed")
                root.syncInProgress = false
                return
            }

            nextSyncTokens[currentCalendarId] = String(nextToken || "")
            syncCalendarsRecursively(calendarIds, index + 1, workingMap, nextSyncTokens, forceFullSync)
        })
    }

    function fetchCalendarListWithActiveToken(callback = null) {
        const url = "https://www.googleapis.com/calendar/v3/users/me/calendarList?minAccessRole=reader&maxResults=250"
        requestJson("GET", url, null, root.accessToken, function(status, parsed, rawText) {
            if (status < 200 || status >= 300) {
                console.log("[GoogleCalendarEvents] Could not fetch calendar list:", status, rawText)
                if (typeof callback === "function")
                    callback(false)
                return
            }

            const items = parsed && Array.isArray(parsed.items) ? parsed.items : []
            const mapped = Array.isArray(items)
                ? items.map(function(item) {
                    return {
                        "id": String(item && item.id ? item.id : ""),
                        "name": String(item && (item.summaryOverride || item.summary || item.id) ? (item.summaryOverride || item.summary || item.id) : ""),
                        "primary": Boolean(item && item.primary),
                        "backgroundColor": String(item && item.backgroundColor ? item.backgroundColor : ""),
                        "foregroundColor": String(item && item.foregroundColor ? item.foregroundColor : ""),
                        "accessRole": String(item && item.accessRole ? item.accessRole : ""),
                    }
                }).filter(function(item) {
                    return item.id.length > 0
                })
                : []

            root.availableCalendars = mapped
            const metadata = {}
            mapped.forEach(function(entry) {
                metadata[entry.id] = {
                    "name": entry.name,
                    "backgroundColor": entry.backgroundColor,
                    "foregroundColor": entry.foregroundColor,
                    "accessRole": entry.accessRole,
                }
            })
            root.calendarMetadataById = metadata

            const explicitSelected = normalizedSelectedCalendarIds(Config.options.calendar.google.selectedCalendarIds)
            if (explicitSelected.length === 0 && !Config.options.calendar.google.selectionInitialized && mapped.length > 0) {
                const preferred = mapped.find(function(entry) {
                    return entry.id === root.legacyCalendarId
                })
                const primary = mapped.find(function(entry) {
                    return entry.primary
                })
                setSelectedCalendarIds([preferred ? preferred.id : (primary ? primary.id : mapped[0].id)])
            }

            if (typeof callback === "function")
                callback(true)
        })
    }

    function fetchEventsPageForCalendar(calendarId, syncTokenValue, pageTokenValue, workingMap, alreadyForcedFullSync, onDone) {
        const queryParts = [
            `singleEvents=true`,
            `showDeleted=true`,
            `maxResults=2500`,
        ]

        if (syncTokenValue && syncTokenValue.length > 0)
            queryParts.push(`syncToken=${encodeURIComponent(syncTokenValue)}`)
        if (pageTokenValue && pageTokenValue.length > 0)
            queryParts.push(`pageToken=${encodeURIComponent(pageTokenValue)}`)

        const activeCalendarId = encodeURIComponent(calendarId)
        const url = `https://www.googleapis.com/calendar/v3/calendars/${activeCalendarId}/events?${queryParts.join("&")}`

        requestJson("GET", url, null, root.accessToken, function(status, parsed, rawText) {
            if (status === 410 && syncTokenValue.length > 0 && !alreadyForcedFullSync) {
                fetchEventsPageForCalendar(calendarId, "", "", workingMap, true, onDone)
                return
            }

            if (status < 200 || status >= 300) {
                const errorMessage = `Sync failed for ${calendarId} (${status}): ${rawText}`
                onDone(false, syncTokenValue, errorMessage)
                return
            }

            applyGoogleItemsToMap(workingMap, calendarId, parsed && Array.isArray(parsed.items) ? parsed.items : [])

            const nextPageToken = String(parsed && parsed.nextPageToken ? parsed.nextPageToken : "")
            if (nextPageToken.length > 0) {
                fetchEventsPageForCalendar(calendarId, syncTokenValue, nextPageToken, workingMap, alreadyForcedFullSync, onDone)
                return
            }

            const nextSyncToken = String(parsed && parsed.nextSyncToken ? parsed.nextSyncToken : "")
            onDone(true, nextSyncToken.length > 0 ? nextSyncToken : syncTokenValue, "")
        })
    }

    function startOauthFlow() {
        if (root.oauthInProgress)
            return

        if (root.oauthClientId.trim().length === 0) {
            root.statusMessage = Translation.tr("Set OAuth client ID first")
            return
        }

        root.oauthInProgress = true
        root.statusMessage = Translation.tr("Waiting for Google authorization...")
        root.lastError = ""

        oauthProcess.runSequence([
            (() => {
                const command = ["python3", root.oauthScriptPath, "--client-id", root.oauthClientId]
                if (root.oauthClientSecret.trim().length > 0)
                    command.push("--client-secret", root.oauthClientSecret)

                oauthProcess.command = command
            }),
            [],
            ((output) => {
                let parsed = null

                try {
                    parsed = JSON.parse(String(output || "").trim())
                } catch (error) {
                    parsed = null
                }

                if (!(parsed && parsed.ok)) {
                    root.lastError = String(parsed && parsed.error ? parsed.error : (output || "OAuth failed"))
                    root.statusMessage = Translation.tr("Google authorization failed")
                    root.oauthInProgress = false
                    return
                }

                root.refreshToken = String(parsed.refresh_token || root.refreshToken || "")
                root.accessToken = String(parsed.access_token || "")
                root.accessTokenExpiresAt = Date.now() + (Number(parsed.expires_in) || 0) * 1000
                root.saveCredentials()

                root.statusMessage = Translation.tr("Google account connected")
                root.oauthInProgress = false
                root.syncNow(true)
            }),
        ])
    }

    function addEvent(dateKey, title, projectId = "", calendarIdOverride = "") {
        const trimmedTitle = String(title || "").trim()
        if (trimmedTitle.length === 0)
            return null

        if (!root.providerReady) {
            notifyEventRequestFailure(0, null, "", Translation.tr("Google Calendar is not configured"))
            return null
        }

        ensureAccessToken(function(success) {
            if (!success) {
                root.lastError = "Could not refresh token before event creation"
                notifyEventRequestFailure(0, null, "", Translation.tr("Could not refresh Google access token"))
                return
            }

            const projectName = projectNameForId(projectId)
            const summary = trimmedTitle

            const eventBody = {
                "summary": summary,
                "extendedProperties": {
                    "private": {
                        "iiProjectId": typeof projectId === "string" ? projectId : "",
                        "iiProjectName": projectName,
                        "iiSource": "archane",
                    },
                },
            }

            eventBody.start = {
                "date": dateKey,
            }
            eventBody.end = {
                "date": nextDateKey(dateKey),
            }

            const requestedCalendarId = String(calendarIdOverride || "").trim()
            const targetCalendarId = requestedCalendarId.length > 0 ? requestedCalendarId : writeCalendarId()
            if (!calendarIsWritable(targetCalendarId)) {
                root.lastError = Translation.tr("No writable selected calendar. Pick a calendar with writer/owner access.")
                notifyEventRequestFailure(403, null, "", root.lastError)
                return
            }
            const activeCalendarId = encodeURIComponent(targetCalendarId)
            const url = `https://www.googleapis.com/calendar/v3/calendars/${activeCalendarId}/events`

            requestJson("POST", url, eventBody, root.accessToken, function(status, parsed, rawText) {
                if (status < 200 || status >= 300) {
                    root.lastError = `Event creation failed (${status}): ${rawText}`
                    notifyEventRequestFailure(status, parsed, rawText, Translation.tr("Google Calendar API rejected the request"))
                    return
                }

                const nextMap = cloneEventsMap(root.eventsByDate)
                applyGoogleItemsToMap(nextMap, targetCalendarId, [parsed])
                root.eventsByDate = nextMap
                persistState()
                notifyEventRequestSuccess(summary, dateKey)
                syncNow(false)
            })
        })

        return {
            "id": `pending-google-${Date.now()}`,
            "title": trimmedTitle,
            "projectId": projectId,
            "createdAt": Date.now(),
            "isGoogle": true,
        }
    }

    function updateEvent(dateKey, googleEventId, title, projectId = "", calendarIdOverride = "") {
        const trimmedTitle = String(title || "").trim()
        if (trimmedTitle.length === 0)
            return

        if (!root.providerReady) {
            notifyEventRequestFailure(0, null, "", Translation.tr("Google Calendar is not configured"))
            return
        }

        const safeEventId = String(googleEventId || "").trim()
        if (safeEventId.length === 0)
            return

        const splitIndex = safeEventId.indexOf(":")
        const sourceCalendarId = splitIndex > 0 ? safeEventId.slice(0, splitIndex) : String(calendarIdOverride || "").trim()
        const targetEventId = splitIndex > 0 ? safeEventId.slice(splitIndex + 1) : safeEventId
        const targetCalendarId = sourceCalendarId.length > 0 ? sourceCalendarId : writeCalendarId()

        if (!calendarIsWritable(targetCalendarId)) {
            root.lastError = Translation.tr("No writable selected calendar. Pick a calendar with writer/owner access.")
            notifyEventRequestFailure(403, null, "", root.lastError)
            return
        }

        ensureAccessToken(function(success) {
            if (!success) {
                root.lastError = "Could not refresh token before event update"
                notifyEventRequestFailure(0, null, "", Translation.tr("Could not refresh Google access token"))
                return
            }

            const projectName = projectNameForId(projectId)
            const summary = trimmedTitle

            const eventBody = {
                "summary": summary,
                "extendedProperties": {
                    "private": {
                        "iiProjectId": typeof projectId === "string" ? projectId : "",
                        "iiProjectName": projectName,
                        "iiSource": "archane",
                    },
                },
            }

            eventBody.start = {
                "date": dateKey,
            }
            eventBody.end = {
                "date": nextDateKey(dateKey),
            }

            const activeCalendarId = encodeURIComponent(targetCalendarId)
            const encodedEventId = encodeURIComponent(targetEventId)
            const url = `https://www.googleapis.com/calendar/v3/calendars/${activeCalendarId}/events/${encodedEventId}`

            requestJson("PATCH", url, eventBody, root.accessToken, function(status, parsed, rawText) {
                if (status < 200 || status >= 300) {
                    root.lastError = `Event update failed (${status}): ${rawText}`
                    notifyEventRequestFailure(status, parsed, rawText, Translation.tr("Google Calendar API rejected the update"))
                    return
                }

                const nextMap = cloneEventsMap(root.eventsByDate)
                applyGoogleItemsToMap(nextMap, targetCalendarId, [parsed])
                root.eventsByDate = nextMap
                persistState()
                notifyEventUpdateSuccess(summary, dateKey)
                syncNow(false)
            })
        })
    }

    function deleteEvent(googleEventId) {
        const safeEventId = String(googleEventId || "").trim()
        if (safeEventId.length === 0)
            return

        if (!root.providerReady)
            return

        const splitIndex = safeEventId.indexOf(":")
        const targetCalendarId = splitIndex > 0 ? safeEventId.slice(0, splitIndex) : writeCalendarId()
        const targetEventId = splitIndex > 0 ? safeEventId.slice(splitIndex + 1) : safeEventId
        const googleEventKey = `${targetCalendarId}::${targetEventId}`

        ensureAccessToken(function(success) {
            if (!success) {
                root.lastError = "Could not refresh token before deleting event"
                return
            }

            const activeCalendarId = encodeURIComponent(targetCalendarId)
            const encodedEventId = encodeURIComponent(targetEventId)
            const url = `https://www.googleapis.com/calendar/v3/calendars/${activeCalendarId}/events/${encodedEventId}`

            requestJson("DELETE", url, null, root.accessToken, function(status, _, rawText) {
                if (status < 200 || status >= 299) {
                    root.lastError = `Event delete failed (${status}): ${rawText}`
                    return
                }

                const nextMap = cloneEventsMap(root.eventsByDate)
                removeGoogleEventFromMap(nextMap, googleEventKey)
                root.eventsByDate = nextMap
                persistState()
                syncNow(false)
            })
        })
    }

    function refresh() {
        googleCalendarStateFileView.reload()
    }

    // True once the cached state has been parsed/hydrated. Gates the initial sync and auto-sync so
    // neither fires during the freeze-prone startup window before the cache is even loaded.
    property bool startupHydrated: false

    // Caches written before per-event htmlLinks were stored can't be healed by
    // an incremental sync (a syncToken only returns events that changed), so
    // the session's first sync upgrades itself to a full resync when any
    // cached Google event is missing its link. Checked once.
    property bool linkBackfillChecked: false
    function needsLinkBackfill() {
        if (root.linkBackfillChecked)
            return false

        const dateKeys = Object.keys(root.eventsByDate)
        for (let i = 0; i < dateKeys.length; i++) {
            const entries = root.eventsByDate[dateKeys[i]] || []
            for (let j = 0; j < entries.length; j++) {
                const entry = entries[j]
                if (entry && entry.source === "google" && typeof entry.htmlLink !== "string") {
                    root.linkBackfillChecked = true
                    console.log("[GoogleCalendarEvents] Cached events predate per-event links, running a full resync")
                    return true
                }
            }
        }

        root.linkBackfillChecked = true
        return false
    }

    Component.onCompleted: {
        // Credential load is cheap and gates providerReady, so do it now. The heavy part - parsing &
        // cloning a potentially multi-MB cache - is deferred off the first-paint path (see the timer
        // below) so a large calendar can't freeze the shell on launch.
        loadCredentialsIfPossible()
        startupHydrateTimer.start()
    }

    Timer {
        id: startupHydrateTimer
        interval: Math.max(0, Config.options.calendar.google.startupLoadDelayMs)
        repeat: false
        onTriggered: {
            root.refresh()
            root.startupHydrated = true
            if (root.providerReady)
                root.syncNow(root.needsLinkBackfill())
        }
    }

    onProviderReadyChanged: {
        // Only sync from this signal once the cache is hydrated; the startup timer fires the first
        // sync itself, so we don't want this racing ahead of it on the launch critical path.
        if (root.providerReady && root.startupHydrated)
            root.syncNow(root.needsLinkBackfill())
    }

    onSelectedCalendarIdsHashChanged: {
        const selected = selectedCalendarSet()
        const nextTokens = cloneSyncTokenMap(root.syncTokensByCalendar)
        Object.keys(nextTokens).forEach(function(calendarId) {
            if (!selected[calendarId])
                delete nextTokens[calendarId]
        })
        root.syncTokensByCalendar = nextTokens

        if (root.cacheLoaded) {
            const filteredMap = cloneEventsMap(root.eventsByDate)
            filterEventsBySelectedCalendars(filteredMap)
            root.eventsByDate = filteredMap
        }
        persistState()

        if (root.providerReady)
            root.syncNow(false)
    }

    Connections {
        target: KeyringStorage
        function onLoadedChanged() {
            root.loadCredentialsIfPossible()
        }
        function onDataChanged() {
            root.loadCredentialsIfPossible()
        }
    }

    Timer {
        // Gated on startupHydrated so triggeredOnStart can't fire an initial sync (network + full
        // state rewrite) during the launch window before the cache is loaded.
        interval: Math.max(1, Config.options.calendar.google.syncIntervalMinutes) * 60 * 1000
        running: Config.options.calendar.google.autoSync && root.providerReady && root.startupHydrated
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.syncNow(root.needsLinkBackfill())
        }
    }

    MultiTurnProcess {
        id: oauthProcess
    }

    FileView {
        id: googleCalendarStateFileView
        path: Qt.resolvedUrl(root.filePath)

        onLoaded: {
            const fileContents = googleCalendarStateFileView.text()
            let parsedFile = {}

            try {
                parsedFile = JSON.parse(fileContents)
            } catch (error) {
                parsedFile = {}
            }

            const parsedSyncTokens = parsedFile.syncTokens && typeof parsedFile.syncTokens === "object"
                ? parsedFile.syncTokens
                : {}

            const existingSelection = normalizedSelectedCalendarIds(Config.options.calendar.google.selectedCalendarIds)
            if (existingSelection.length === 0 && !Config.options.calendar.google.selectionInitialized) {
                const selectedFromState = Array.isArray(parsedFile.selectedCalendarIds)
                    ? parsedFile.selectedCalendarIds
                    : []
                const fallbackId = String(parsedFile.calendarId || root.legacyCalendarId || "primary")
                const fromState = selectedFromState.length > 0 ? selectedFromState : [fallbackId]
                setSelectedCalendarIds(fromState)
            }

            root.syncTokensByCalendar = cloneSyncTokenMap(parsedSyncTokens)
            root.eventsByDate = parsedFile.events && typeof parsedFile.events === "object"
                ? cloneEventsMap(parsedFile.events)
                : ({})

            root.cacheLoaded = true
            console.log("[GoogleCalendarEvents] State file loaded with", Object.keys(root.eventsByDate).length, "date(s)")
        }

        onLoadFailed: (error) => {
            if (error == FileViewError.FileNotFound) {
                root.syncTokensByCalendar = ({})
                root.eventsByDate = ({})
                persistState()
            } else {
                console.log("[GoogleCalendarEvents] Error loading state file:", error)
            }
            root.cacheLoaded = true
        }
    }
}
