pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions
import Quickshell.Hyprland

// archane: keyboard click sounds (Super+K), ported from the old archane shell.
// wayclick.sh toggles a small per-user Python runner that plays a .wav from
// ~/.config/wayclick/audio_pack_1 on each key press. `enabled` follows whether
// that runner is alive. The island shows a keyboard icon while it's on.
Singleton {
    id: root

    readonly property string scriptPath: FileUtils.trimFileProtocol(`${Directories.scriptPath}/keyboard/wayclick.sh`)
    readonly property string runnerPattern: `${FileUtils.trimFileProtocol(Directories.home)}/contained_apps/uv/wayclick/runner.py`
    readonly property string runnerPatternRegex: root.runnerPattern.replace(/runner\.py$/, "[r]unner.py")
    property bool enabled: false

    function refreshState() {
        if (!fetchStateProc.running)
            fetchStateProc.running = true;
    }

    function runToggleScript() {
        Quickshell.execDetached([root.scriptPath]);
        stateRefreshTimer.restart();
    }

    function toggle() {
        runToggleScript();
    }

    function enable() {
        if (root.enabled)
            return;
        runToggleScript();
    }

    function disable() {
        if (!root.enabled)
            return;
        runToggleScript();
    }

    Process {
        id: fetchStateProc
        running: true
        command: [
            "bash",
            "-lc",
            `pgrep -u \"$USER\" -f '${StringUtils.shellSingleQuoteEscape(root.runnerPatternRegex)}' >/dev/null`
        ]
        onExited: (exitCode, exitStatus) => {
            root.enabled = exitCode === 0;
        }
    }

    Timer {
        id: pollingTimer
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshState()
    }

    Timer {
        id: stateRefreshTimer
        interval: 350
        repeat: false
        onTriggered: root.refreshState()
    }

    IpcHandler {
        target: "keyboardClick"

        function toggle(): void {
            root.toggle();
        }

        function on(): void {
            root.enable();
        }

        function off(): void {
            root.disable();
        }
    }

    GlobalShortcut {
        name: "keyboardClickToggle"
        description: "Toggles keyboard click sounds"
        onPressed: root.toggle()
    }
}
