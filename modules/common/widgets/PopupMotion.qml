import QtQuick
import qs.modules.common

/**
 * The enter animation shared by tooltips and the bar's popups, played once on creation unless
 * `animate` is false. There is no exit animation, because the surface is destroyed on close.
 *
 * `target` grows from its own `transformOrigin` and overshoots its final size by about a tenth of
 * the distance travelled, so its window needs that much room around it. A window's input mask must
 * not be cut from `target` or anything inside it: Region maps an item through its scale but does
 * not follow the scale as it changes, which would leave the mask at the starting size.
 */
Item {
    id: root

    required property Item target
    property bool animate: true
    /// Large surfaces should start closer to 1, because the edges travel further at the same scale.
    property real startScale: 0.8

    visible: false

    Component.onCompleted: {
        if (!root.animate)
            return;
        root.target.opacity = 0;
        root.target.scale = root.startScale;
        enter.start();
    }

    ParallelAnimation {
        id: enter

        NumberAnimation {
            target: root.target
            property: "scale"
            from: root.startScale
            to: 1
            duration: 350
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animation.expressiveFastSpatial
        }

        NumberAnimation {
            target: root.target
            property: "opacity"
            from: 0
            to: 1
            duration: 150
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animation.expressiveEffects
        }
    }
}
