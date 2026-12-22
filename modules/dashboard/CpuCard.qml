import QtQuick
import qs.modules.common
import qs.services
import "warning_state.js" as Warning

/**
 * CPU usage over the last minute, with the package temperature beside it. Temperature is not
 * plotted because degrees and percent share no scale. The two readings warn independently: a
 * busy machine is not necessarily a hot one.
 */
PerformanceCard {
    id: root

    readonly property bool usageWarning: Warning.atThreshold(ResourceUsage.cpuUsage, Warning.CPU_USAGE)
    readonly property bool temperatureWarning: Warning.temperatureWarning(ResourceUsage.cpuTemperature, ResourceUsage.cpuTemperatureCritical)

    // 0°C is a valid reading, so a missing sensor is null rather than zero.
    readonly property bool temperatureAvailable: ResourceUsage.cpuTemperature !== null
    readonly property string temperatureText: root.temperatureAvailable ? `${ResourceUsage.cpuTemperature}°C` : "—"
    readonly property string criticalText: root.temperatureAvailable && ResourceUsage.cpuTemperatureCritical !== null ? `Critical ${ResourceUsage.cpuTemperatureCritical}°C` : ""

    symbol: "developer_board"
    title: "CPU"

    Row {
        id: headline

        anchors.top: parent.top
        anchors.left: parent.left
        spacing: 2

        Text {
            text: Math.round(ResourceUsage.cpuUsage * 100)
            font.family: Appearance.font.family.main
            font.pixelSize: 36
            color: root.usageWarning ? Appearance.colors.colError : Appearance.colors.colOnLayer2
            anchors.bottom: parent.bottom

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.animation.elementMove.duration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animation.expressiveEffects
                }
            }
        }

        Text {
            text: "%"
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.colors.colSubtext
            anchors.bottom: parent.bottom
            // Lines the unit up with the figure's digits.
            anchors.bottomMargin: 6
        }
    }

    Column {
        anchors.top: parent.top
        anchors.right: parent.right
        spacing: 2

        Text {
            text: root.temperatureText
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.larger
            color: root.temperatureWarning ? Appearance.colors.colError : Appearance.colors.colOnLayer2
            anchors.right: parent.right

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.animation.elementMove.duration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animation.expressiveEffects
                }
            }
        }

        Text {
            text: root.criticalText
            visible: root.criticalText !== ""
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            anchors.right: parent.right
        }
    }

    TimeseriesPlot {
        anchors.top: headline.bottom
        anchors.topMargin: 6
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        primaryRole: "cpuUsage"
        primaryKey: "Usage"
        primaryColor: Appearance.colors.colPrimary
        // Fixed, because a usage plot that rescaled would draw a quiet minute and a saturated
        // one as the same shape.
        maximum: 1
    }
}
