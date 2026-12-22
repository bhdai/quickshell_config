import qs.modules.common
import qs.modules.common.widgets
import QtQuick

GroupButton {
    id: button
    property string buttonIcon

    // Subclasses that bring their own contentItem should colour it with this.
    readonly property color colForeground: toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer0

    baseWidth: 50
    baseHeight: 50
    clickedWidth: baseWidth + 8
    toggled: false
    buttonRadius: toggled ? Appearance.rounding.small : Appearance.rounding.large
    // Derived rather than taken from rounding.full, whose 9999 would spend most of the animation
    // on values that are already clamped.
    buttonRadiusPressed: baseHeight / 2
    bounce: true

    contentItem: MaterialSymbol {
        anchors.centerIn: parent
        iconSize: 22
        fill: toggled ? 1 : 0
        color: button.colForeground
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: buttonIcon

        Behavior on color {
            ColorAnimation {
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.expressiveEffects
            }
        }
    }
}
