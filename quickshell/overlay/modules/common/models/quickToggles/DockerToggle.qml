import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Quick-toggle façade over the Docker singleton service.
// State + polling live there; this model only maps to the QuickToggle API.
QuickToggleModel {
    id: root
    name: Translation.tr("Docker")
    icon: "deployed_code"
    available: true
    hasStatusText: true

    toggled: Docker.available
    statusText: Docker.available
        ? (Docker.runningCount > 0
            ? Translation.tr("%1 running").arg(Docker.runningCount)
            : Translation.tr("idle"))
        : Translation.tr("stopped")
    tooltipText: Docker.available
        ? Translation.tr("%1 · %2 running / %3 total (click to manage)")
              .arg(Docker.engine).arg(Docker.runningCount).arg(Docker.totalCount)
        : Translation.tr("Docker/Podman daemon not reachable")

    mainAction: () => Docker.openPicker()
}
