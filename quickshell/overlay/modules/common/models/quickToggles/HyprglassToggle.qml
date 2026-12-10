import QtQuick
import qs.services
import qs.modules.common

// archane: quick toggle for the hyprglass frosted-glass effect. Hidden when
// the plugin isn't loaded (see services/HyprGlass.qml).
QuickToggleModel {
    name: Translation.tr("Glass effect")
    icon: "blur_on"
    available: HyprGlass.available
    toggled: HyprGlass.enabled
    statusText: HyprGlass.enabled ? Translation.tr("On") : Translation.tr("Off")
    mainAction: () => HyprGlass.toggle()
    tooltipText: Translation.tr("Hyprglass frosted glass")
}
