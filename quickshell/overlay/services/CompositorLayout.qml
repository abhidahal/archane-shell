pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.modules.common.models.hyprland

/**
 * Tracks and switches the active Hyprland window layout
 * (dwindle / master / scrolling) via HyprlandConfig.
 */
Singleton {
    id: root

    readonly property var availableLayouts: ["dwindle", "master", "scrolling"]
    property string currentLayout: "dwindle"

    // Reactive read of the live Hyprland option. HyprlandConfigOption
    // auto-fetches on completion and re-fetches on every Hyprland reload.
    HyprlandConfigOption {
        id: layoutOption
        key: "general:layout"
        onValueChanged: {
            if (typeof layoutOption.value === "string"
                    && root.availableLayouts.includes(layoutOption.value)) {
                root.currentLayout = layoutOption.value;
            }
        }
    }

    // Apply a layout. Optimistically updates currentLayout for immediate UI
    // feedback; HyprlandConfig.set records it in shellOverrides and applies it
    // live via `hyprctl eval`.
    function setLayout(name) {
        if (!availableLayouts.includes(name))
            return;
        root.currentLayout = name;
        layoutOption.setValue(name);
    }

    function cycleLayout() {
        const idx = availableLayouts.indexOf(currentLayout);
        const next = availableLayouts[(idx + 1) % availableLayouts.length];
        setLayout(next);
    }

    function iconFor(name) {
        switch (name) {
        case "master":
            return "view_sidebar";
        case "scrolling":
            return "view_column";
        case "dwindle":
        default:
            return "account_tree";
        }
    }

    function displayNameFor(name) {
        switch (name) {
        case "master":
            return Translation.tr("Master");
        case "scrolling":
            return Translation.tr("Scrolling");
        case "dwindle":
        default:
            return Translation.tr("Dwindle");
        }
    }
}
