import QtQuick
import qs.modules.common

/**
 * Colour transition at M3 slow-effects. Port of caelestia's CAnim.qml.
 */
ColorAnimation {
    duration: Appearance.animationCurves.expressiveSlowEffectsDuration
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Appearance.animationCurves.expressiveSlowEffects
}
