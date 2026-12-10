pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.modules.common
import qs.modules.common.functions

/**
 * archane: runtime control for the hyprglass Hyprland plugin (frosted glass),
 * which hypr/hyprland/plugins.lua configures at startup when it's loaded.
 *
 * - available: the plugin is loaded (hyprpm); the quick toggle reads "Not installed" otherwise.
 * - enabled: on/off, saved in ~/.local/state/quickshell/user/hyprglass.json so
 *   it survives shell reloads and Hyprland restarts. plugins.lua turns the
 *   effect on at every Hyprland start (and a config reload resets it), so the
 *   saved state is re-applied whenever the plugin shows up.
 * - The glass tint follows the live Material You theme: the primary colour is
 *   pushed as a subtle tint whenever the palette changes.
 */
Singleton {
    id: root
    property bool available: false
    property bool enabled: true
    readonly property string statePath: FileUtils.trimFileProtocol(`${Directories.state}/user/hyprglass.json`)

    // ~13% alpha of the theme primary: enough to tie the glass to the palette
    // without staining what's behind it.
    readonly property real tintAlpha: 0.13

    function evalLua(lua) {
        // Guarded so a missing plugin no-ops instead of erroring
        Quickshell.execDetached(["hyprctl", "eval", `if hl.plugin.hyprglass then ${lua} end`]);
    }

    // Push the on/off state to Hyprland (no save)
    function applyEnabled() {
        root.evalLua(`hl.plugin.hyprglass.config({ enabled = ${root.enabled} })`);
    }

    function setEnabled(on) {
        root.enabled = on;
        root.applyEnabled();
        stateFile.setText(JSON.stringify({ enabled: on }));
    }

    function toggle() {
        root.setEnabled(!root.enabled);
    }

    // Re-detect the plugin (e.g. after hyprpm enable without a re-login)
    function recheck() {
        detect.running = true;
    }

    function toRgbaHex(color, alpha) {
        const to2 = c => Math.round(c * 255).toString(16).padStart(2, "0");
        return `0x${to2(color.r)}${to2(color.g)}${to2(color.b)}${to2(alpha)}`;
    }

    function applyThemeTint() {
        if (!root.available) return;
        const tint = root.toRgbaHex(Appearance.m3colors.m3primary, root.tintAlpha);
        root.evalLua(`hl.plugin.hyprglass.config({ tint_color = ${tint} })`);
    }

    // After a config reload plugins.lua has reset the preset: put our state back
    function reapply() {
        root.applyThemeTint();
        if (root.available && !root.enabled) root.applyEnabled();
    }

    Process {
        id: detect
        command: ["hyprctl", "-j", "plugin", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const was = root.available;
                root.available = /hyprglass/i.test(text);
                if (root.available && !was) root.reapply();
            }
        }
    }

    FileView {
        id: stateFile
        path: Qt.resolvedUrl(root.statePath)
        onLoaded: {
            try {
                const saved = JSON.parse(stateFile.text());
                if (typeof saved.enabled === "boolean") root.enabled = saved.enabled;
            } catch (e) {}
            if (root.available && !root.enabled) root.applyEnabled();
        }
        // No file yet: keep the default (on)
    }

    Connections {
        target: Appearance.m3colors
        function onM3primaryChanged() {
            themeTintDebounce.restart();
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") reloadDebounce.restart();
        }
    }

    // matugen updates land as a burst of colour changes
    Timer {
        id: themeTintDebounce
        interval: 500
        onTriggered: root.applyThemeTint()
    }

    Timer {
        id: reloadDebounce
        interval: 500
        onTriggered: {
            detect.running = true;
            root.reapply();
        }
    }

    // First check once the compositor is settled (plugins load at startup)
    Timer {
        interval: 3000
        running: true
        onTriggered: detect.running = true
    }
}
