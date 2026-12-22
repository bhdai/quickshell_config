import QtQuick
import qs.modules.common
import qs.services
import "warning_state.js" as Warning

/**
 * RAM and swap on one plot, so that a machine spilling from one into the other is visible as a
 * single event. Swap warns independently and at a lower threshold, because heavy paging can
 * start while RAM is still under its own.
 */
PerformanceCard {
    id: root

    readonly property bool memoryWarning: Warning.atThreshold(ResourceUsage.memoryUsedPercentage, Warning.MEMORY_USAGE)
    readonly property bool swapWarning: Warning.atThreshold(ResourceUsage.swapUsedPercentage, Warning.SWAP_USAGE)

    // A machine without swap shows no swap reading, because a zero would look like swap that is
    // configured and empty.
    readonly property bool swapConfigured: ResourceUsage.swapTotal > 0

    symbol: "memory"
    title: "Memory"

    Row {
        id: headline

        anchors.top: parent.top
        anchors.left: parent.left
        spacing: 2

        Text {
            text: Math.round(ResourceUsage.memoryUsedPercentage * 100)
            font.family: Appearance.font.family.main
            font.pixelSize: 36
            color: root.memoryWarning ? Appearance.colors.colError : Appearance.colors.colOnLayer2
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

        Text {
            text: `${ResourceUsage.memoryUsedString} / ${ResourceUsage.memoryTotalString}`
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.colors.colSubtext
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            leftPadding: 8
        }
    }

    Column {
        anchors.top: parent.top
        anchors.right: parent.right
        spacing: 2
        visible: root.swapConfigured

        Text {
            text: "Swap"
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            anchors.right: parent.right
        }

        Text {
            text: `${ResourceUsage.swapUsedString} / ${ResourceUsage.swapTotalString}`
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.larger
            color: root.swapWarning ? Appearance.colors.colError : Appearance.colors.colOnLayer2
            anchors.right: parent.right

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.animation.elementMove.duration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animation.expressiveEffects
                }
            }
        }
    }

    TimeseriesPlot {
        anchors.top: headline.bottom
        anchors.topMargin: 6
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        primaryRole: "memoryUsedPercentage"
        primaryKey: "RAM"
        primaryColor: Appearance.colors.colPrimary
        secondaryRole: root.swapConfigured ? "swapUsedPercentage" : ""
        secondaryKey: root.swapConfigured ? "Swap" : ""
        secondaryColor: Appearance.colors.colTertiary
        // Fixed, because a moving scale would draw a half-full machine and a full one as the
        // same shape.
        maximum: 1
    }
}
