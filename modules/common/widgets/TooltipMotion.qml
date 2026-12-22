import QtQuick
import qs.modules.common

/**
 * The tooltip's enter animation, played once on creation unless `animate` is false. There is no
 * exit animation, because the surface is gone as soon as the pointer leaves.
 */
Item {
    id: root

    required property Item target
    property bool animate: true

    visible: false

    Component.onCompleted: {
        if (!root.animate)
            return;
        root.target.opacity = 0;
        root.target.scale = 0.8;
        enter.start();
    }

    ParallelAnimation {
        id: enter

        NumberAnimation {
            target: root.target
            property: "scale"
            from: 0.8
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
