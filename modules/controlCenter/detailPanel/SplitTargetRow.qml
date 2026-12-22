import qs.modules.common
import qs.modules.common.widgets
import QtQuick

/**
 * A list row with two press targets: the body and a trailing gear that opens details.
 *
 * Row content goes in the default slot; anchor it to `parent`. The row's height does not follow
 * the content's, which would create a binding loop.
 */
Item {
    id: root

    property bool trailingVisible: true
    property string trailingIcon: "applications-system-symbolic"
    // Painted once behind both targets, so that a filled row reads as a single shape.
    property color colBackground: "transparent"
    property color colBackgroundHover: Appearance.colors.colLayer1Hover
    property color colDivider: Appearance.colors.colOutlineVariant
    property color colTrailing: Appearance.colors.colOnLayer1
    // Extra space after the gear, for a filled row whose edge is visible.
    property real trailingPadding: 0
    default property alias bodyData: bodySlot.data

    signal bodyClicked
    signal trailingClicked

    implicitHeight: 64

    Rectangle {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: root.colBackground

        Behavior on color {
            ColorAnimation {
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.expressiveEffects
            }
        }
    }

    RippleButton {
        id: body

        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
            right: root.trailingVisible ? divider.left : parent.right
            rightMargin: root.trailingVisible ? 8 : 0
        }
        padding: 0
        buttonRadius: Appearance.rounding.normal
        // Not transparent: fading in from rgba(0,0,0,0) flashes dark over a filled row.
        colBackground: root.colBackground
        colBackgroundHover: root.colBackgroundHover
        colRipple: Appearance.colors.colPrimary

        onClicked: root.bodyClicked()

        contentItem: Item {
            id: bodySlot
        }
    }

    Rectangle {
        id: divider

        anchors {
            right: gear.left
            rightMargin: 8
            verticalCenter: parent.verticalCenter
        }
        visible: root.trailingVisible
        implicitWidth: 1
        implicitHeight: 24
        color: root.colDivider
    }

    RippleButton {
        id: gear

        anchors {
            right: parent.right
            rightMargin: root.trailingPadding
            verticalCenter: parent.verticalCenter
        }
        visible: root.trailingVisible
        padding: 0
        implicitWidth: 44
        implicitHeight: 44
        buttonRadius: Appearance.rounding.full
        colBackground: root.colBackground
        colBackgroundHover: root.colBackgroundHover
        colRipple: Appearance.colors.colPrimary

        onClicked: root.trailingClicked()

        contentItem: Item {
            CustomIcon {
                anchors.centerIn: parent
                width: 20
                height: 20
                source: root.trailingIcon
                colorize: true
                color: root.colTrailing
            }
        }
    }
}
