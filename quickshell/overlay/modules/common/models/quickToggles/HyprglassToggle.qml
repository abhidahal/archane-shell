import QtQuick
import Quickshell
import qs.services
import qs.modules.common

// archane: quick toggle for the hyprglass frosted-glass effect. Always shown;
// without the plugin it reads "Not installed" and a click explains the setup
// (see services/HyprGlass.qml, archane post-install).
QuickToggleModel {
    name: Translation.tr("Glass effect")
    icon: "blur_on"
    available: true
    toggled: HyprGlass.available && HyprGlass.enabled
    statusText: !HyprGlass.available ? Translation.tr("Not installed")
        : HyprGlass.enabled ? Translation.tr("On") : Translation.tr("Off")
    mainAction: () => {
        if (HyprGlass.available) {
            HyprGlass.toggle();
            return;
        }
        HyprGlass.recheck(); // maybe it was just installed
        Quickshell.execDetached(["notify-send", "-a", "Shell",
            Translation.tr("Glass effect isn't installed"),
            Translation.tr("Inside Hyprland, run: archane post-install\n(or: hyprpm update && hyprpm add https://github.com/hyprnux/hyprglass && hyprpm enable hyprglass)\nIf hyprpm sits at \"Cloning\", run warp-cli connect first.")]);
    }
    tooltipText: HyprGlass.available ? Translation.tr("Hyprglass frosted glass")
        : Translation.tr("Hyprglass plugin not loaded: click for setup")
}
