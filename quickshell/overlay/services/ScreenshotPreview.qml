pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// archane: hands a just-taken screenshot to ScreenshotPreviewOverlay (ported from the
// old archane shell). The selector window closes right away, so this singleton owns
// the short delay before the preview shows.
Singleton {
    id: root

    property string imagePath: ""
    property string sourceScreen: ""
    property real lastSetAt: 0

    property string pendingPath: ""
    property string pendingScreen: ""

    signal imageSaved(string path, string screenName)

    function show(path, screen, delayMs = 0) {
        const safePath = String(path || "").trim()
        if (safePath.length === 0)
            return

        if (delayMs > 0) {
            root.pendingPath = safePath
            root.pendingScreen = String(screen || "").trim()
            showTimer.interval = delayMs
            showTimer.restart()
            return
        }

        root.imagePath = safePath
        root.sourceScreen = String(screen || "").trim()
        root.lastSetAt = Date.now()
        root.imageSaved(root.imagePath, root.sourceScreen)
    }

    function clear() {
        root.imagePath = ""
        root.sourceScreen = ""
    }

    Timer {
        id: showTimer
        interval: 400
        repeat: false
        onTriggered: {
            const path = root.pendingPath
            const screen = root.pendingScreen
            root.pendingPath = ""
            root.pendingScreen = ""
            if (path.length === 0)
                return
            root.imagePath = path
            root.sourceScreen = screen
            root.lastSetAt = Date.now()
            root.imageSaved(path, screen)
        }
    }

    // `qs -c archane ipc call screenshotPreview preview <file>` - preview any image
    IpcHandler {
        target: "screenshotPreview"
        function preview(path: string): void { root.show(path, "", 0) }
        function close(): void { root.clear() }
    }
}
