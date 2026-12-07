pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Polls docker/podman once and shares state across the bar indicator, the
// sidebar quick toggle, and the keybind/IPC picker launcher. One source of
// truth for the daemon status + running-container count.
Singleton {
    id: root
    property bool available: false                // daemon reachable?
    property string engine: "docker"              // "docker" | "podman"
    property int runningCount: 0
    property int totalCount: 0

    function openPicker() {
        Quickshell.execDetached([
            "bash", "-lc", "~/.config/hypr/hyprland/scripts/docker-picker.sh"
        ]);
    }

    IpcHandler {
        target: "docker"
        function open(): void { root.openPicker() }
    }

    GlobalShortcut {
        name: "dockerOpen"
        description: "Open the docker/podman picker"
        onPressed: root.openPicker()
    }

    Process {
        id: poll
        command: ["bash", "-lc", `
            for e in docker podman; do
                if command -v "$e" >/dev/null && "$e" ps >/dev/null 2>&1; then
                    r=$("$e" ps -q 2>/dev/null | wc -l)
                    t=$("$e" ps -aq 2>/dev/null | wc -l)
                    echo "$e|$r|$t"
                    exit 0
                fi
            done
            echo ""
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = (text || "").trim();
                if (line.length === 0) {
                    root.available = false;
                    root.runningCount = 0;
                    root.totalCount = 0;
                    return;
                }
                const parts = line.split("|");
                root.engine = parts[0] || "docker";
                root.runningCount = parseInt(parts[1] || "0", 10);
                root.totalCount   = parseInt(parts[2] || "0", 10);
                root.available = true;
            }
        }
    }

    Timer {
        interval: 15000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: poll.running = true
    }
}
