import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

MouseArea {
    id: root

    implicitWidth: batteryBody.implicitWidth + 20
    implicitHeight: 30

    hoverEnabled: true
    onClicked: popup.isOpen = !popup.isOpen

    Rectangle {
        anchors.fill: parent
        radius: popup.isOpen ? 10 : height / 2
        color: popup.isOpen ? Appearance.colors.colSecondaryContainer : root.containsMouse ? Appearance.colors.colLayer2Hover : "transparent"

        Behavior on radius {
            NumberAnimation {
                duration: 350
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.expressiveFastSpatial
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.expressiveEffects
            }
        }
    }

    BatteryBody {
        id: batteryBody
        anchors.centerIn: parent

        percentage: Battery.percentage
        isCharging: Battery.isCharging
        isPluggedIn: Battery.isPluggedIn
        isCritical: Battery.isCritical
        foreground: "white"
    }

    BatteryPopup {
        id: popup
        screen: root.QsWindow.window?.screen ?? null
    }
}
