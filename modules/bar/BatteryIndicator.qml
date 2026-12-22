import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import qs.services
import qs.modules.common.widgets

MouseArea {
    id: root
    property bool borderless: true

    implicitWidth: batteryBody.implicitWidth
    // Taller than the battery graphic, to make the hover target easier to reach.
    implicitHeight: 18

    hoverEnabled: true

    BatteryBody {
        id: batteryBody
        anchors.centerIn: parent

        percentage: Battery.percentage
        isCharging: Battery.isCharging
        isPluggedIn: Battery.isPluggedIn
        isCritical: Battery.isCritical
        foreground: "white"
    }

    Tooltip {
        target: root
        side: Tooltip.Side.Below
        variant: TooltipContainer.Variant.Rich
        contentComponent: batteryDetails
    }

    Component {
        id: batteryDetails
        BatteryDetails {}
    }
}
