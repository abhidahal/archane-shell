pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.functions
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property var filePath: Directories.pinBoardPath
    property var list: []

    function persist() {
        const payload = {
            "version": 1,
            "items": root.list,
        }
        pinsFileView.setText(JSON.stringify(payload))
    }

    function generateId() {
        return `${Date.now()}-${Math.floor(Math.random() * 1000000)}`
    }

    function looksLikeUrl(text) {
        if (!text || typeof text !== "string")
            return false

        const t = text.trim()
        if (t.length === 0)
            return false

        if (/^(https?|ftp):\/\//i.test(t))
            return true

        return /^[^\s\/]+\.[^\s]+$/.test(t)
    }

    function normalizeUrl(text) {
        const t = (text || "").trim()
        if (t.length === 0)
            return ""

        if (/^(https?|ftp):\/\//i.test(t))
            return t

        return `https://${t}`
    }

    function normalizeItem(item) {
        const safeItem = item || {}
        let type = `${safeItem.type || ""}`.toLowerCase()
        let content = String(safeItem.content || "").trim()
        const homeDir = FileUtils.trimFileProtocol(Directories.home)

        if (content.startsWith("file://"))
            content = FileUtils.trimFileProtocol(content)
        if (content.startsWith("~/"))
            content = `${homeDir}/${content.slice(2)}`

        if (type.length === 0) {
            if (content.startsWith("/") || content.startsWith("~/") || content.startsWith("file://"))
                type = "file"
            else if (looksLikeUrl(content))
                type = "link"
            else
                type = "text"
        }

        if (type === "link")
            content = normalizeUrl(content)

        if (!["file", "link", "text"].includes(type))
            type = "text"

        return {
            "id": typeof safeItem.id === "string" && safeItem.id.length > 0 ? safeItem.id : generateId(),
            "type": type,
            "content": content,
            "createdAt": Number(safeItem.createdAt) > 0 ? Number(safeItem.createdAt) : Date.now(),
            "locked": Boolean(safeItem.locked),
            "hidden": Boolean(safeItem.hidden),
        }
    }

    function addItem(item) {
        const normalized = normalizeItem(item)
        if (normalized.content.length === 0)
            return null

        root.list = root.list.concat([normalized])
        persist()
        return normalized
    }

    function addFilePath(path) {
        const nicePath = FileUtils.trimFileProtocol(String(path || "").trim())
        if (nicePath.length === 0)
            return null

        return addItem({
            "type": "file",
            "content": nicePath,
        })
    }

    function addFromText(text) {
        const content = String(text || "").trim()
        if (content.length === 0)
            return null

        if (content.startsWith("/") || content.startsWith("~/") || content.startsWith("file://")) {
            return addItem({
                "type": "file",
                "content": content,
            })
        }

        if (looksLikeUrl(content)) {
            return addItem({
                "type": "link",
                "content": content,
            })
        }

        return addItem({
            "type": "text",
            "content": content,
        })
    }

    function addFromInput(input) {
        const raw = String(input || "")
        if (raw.trim().length === 0)
            return
        // Keep multiline content in a single pin item.
        addFromText(raw)
    }

    function removeItem(index) {
        if (index < 0 || index >= root.list.length)
            return

        if (Boolean(root.list[index].locked))
            return

        const copy = root.list.slice(0)
        copy.splice(index, 1)
        root.list = copy
        persist()
    }

    function setLocked(index, locked) {
        if (index < 0 || index >= root.list.length)
            return

        const copy = root.list.slice(0)
        copy[index] = Object.assign({}, copy[index], {
            "locked": Boolean(locked),
        })
        root.list = copy
        persist()
    }

    function toggleLocked(index) {
        if (index < 0 || index >= root.list.length)
            return
        setLocked(index, !Boolean(root.list[index].locked))
    }

    function setHidden(index, hidden) {
        if (index < 0 || index >= root.list.length)
            return

        const copy = root.list.slice(0)
        copy[index] = Object.assign({}, copy[index], {
            "hidden": Boolean(hidden),
        })
        root.list = copy
        persist()
    }

    function toggleHidden(index) {
        if (index < 0 || index >= root.list.length)
            return
        setHidden(index, !Boolean(root.list[index].hidden))
    }

    function clear() {
        // Keep locked pins when clearing.
        root.list = root.list.filter(item => Boolean(item?.locked))
        persist()
    }

    function refresh() {
        pinsFileView.reload()
    }

    Component.onCompleted: refresh()

    FileView {
        id: pinsFileView
        path: Qt.resolvedUrl(root.filePath)

        onLoaded: {
            const fileContents = pinsFileView.text()
            let parsedFile = []
            try {
                parsedFile = JSON.parse(fileContents)
            } catch (error) {
                parsedFile = []
            }

            if (Array.isArray(parsedFile)) {
                // Backward compatibility for old array-only format.
                root.list = parsedFile.map(normalizeItem)
            } else {
                root.list = (parsedFile.items || parsedFile.list || []).map(normalizeItem)
            }

            console.log("[Pin Board] File loaded")
        }

        onLoadFailed: (error) => {
            if (error == FileViewError.FileNotFound) {
                console.log("[Pin Board] File not found, creating new file.")
                root.list = []
                persist()
            } else {
                console.log("[Pin Board] Error loading file: " + error)
            }
        }
    }
}
