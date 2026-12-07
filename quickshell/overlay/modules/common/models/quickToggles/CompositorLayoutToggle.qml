import qs.services
import qs.modules.common.models.quickToggles

QuickToggleModel {
    id: root
    name: Translation.tr("Window layout")
    statusText: CompositorLayout.displayNameFor(CompositorLayout.currentLayout)
    icon: CompositorLayout.iconFor(CompositorLayout.currentLayout)
    toggled: false
    tooltipText: Translation.tr("Window layout: ") + CompositorLayout.displayNameFor(CompositorLayout.currentLayout)

    mainAction: () => {
        CompositorLayout.cycleLayout();
    }
}
