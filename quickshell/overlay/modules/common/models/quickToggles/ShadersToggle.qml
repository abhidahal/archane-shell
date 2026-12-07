import QtQuick
import qs.services
import qs.modules.common

QuickToggleModel {
    name: Translation.tr("Shaders")
    tooltipText: Translation.tr("Screen shaders")
    icon: "auto_fix_high"
    toggled: HyprlandAntiFlashbangShader.shaderActive

    mainAction: () => {
        if (HyprlandAntiFlashbangShader.shaderActive)
            HyprlandAntiFlashbangShader.disable();
        else
            HyprlandAntiFlashbangShader.enable();
    }
    hasMenu: true
}
