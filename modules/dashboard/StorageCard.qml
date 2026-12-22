import QtQuick
import QtQuick.Shapes
import qs.modules.common
import qs.services
import "storage_gauge.js" as Gauge
import "warning_state.js" as Warning

/**
 * Root filesystem occupancy. It has no history plot because a filesystem fills over hours and a
 * minute of it would be a flat line. The gauge follows the same Material 3 progress anatomy as
 * `StyledProgressBar`.
 */
PerformanceCard {
    id: root

    // Uses the reading rather than the animated value, which lags behind it while the gauge
    // sweeps.
    readonly property bool occupancyWarning: Warning.atThreshold(ResourceUsage.diskUsedPercentage, Warning.STORAGE_OCCUPANCY)

    readonly property int gaugeSize: 128
    readonly property int gaugeStroke: 8
    // The stroke straddles the path, so the arc sits half a stroke inside the edge.
    readonly property real gaugeRadius: (root.gaugeSize - root.gaugeStroke) / 2

    // Null until the first `df` returns, which is different from an empty filesystem at 0%.
    readonly property bool occupancyKnown: ResourceUsage.diskUsedPercentage !== null

    // Goes from 0 to 1 when the pane loads, which sweeps the gauge up to its reading on every
    // visit.
    property real revealed: 0
    readonly property real shownOccupancy: root.occupancyKnown ? ResourceUsage.diskUsedPercentage * root.revealed : 0
    readonly property var arcs: Gauge.occupancyArcs(root.shownOccupancy, root.gaugeRadius, root.gaugeStroke)

    symbol: "hard_drive"
    title: "Storage"

    Component.onCompleted: root.revealed = 1

    Behavior on revealed {
        NumberAnimation {
            duration: 550
            easing.type: Easing.BezierSpline
            // Not an overshooting curve, because the arc would briefly report a fuller disk.
            easing.bezierCurve: Appearance.animation.expressiveEffects
        }
    }

    Item {
        id: gauge

        width: root.gaugeSize
        height: root.gaugeSize
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: Appearance.colors.colSecondaryContainer
                strokeWidth: root.gaugeStroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: gauge.width / 2
                    centerY: gauge.height / 2
                    radiusX: root.gaugeRadius
                    radiusY: root.gaugeRadius
                    startAngle: root.arcs.trackStartAngle
                    sweepAngle: root.arcs.trackSweep
                }
            }

            ShapePath {
                strokeColor: root.occupancyWarning ? Appearance.colors.colError : Appearance.colors.colSecondary
                strokeWidth: root.gaugeStroke
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                Behavior on strokeColor {
                    ColorAnimation {
                        duration: Appearance.animation.elementMove.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animation.expressiveEffects
                    }
                }

                PathAngleArc {
                    centerX: gauge.width / 2
                    centerY: gauge.height / 2
                    radiusX: root.gaugeRadius
                    radiusY: root.gaugeRadius
                    startAngle: Gauge.START_ANGLE
                    sweepAngle: root.arcs.activeSweep
                }
            }
        }

        // Marks where a full filesystem would end.
        Rectangle {
            readonly property real endAngle: (Gauge.START_ANGLE + Gauge.SWEEP) * Math.PI / 180

            width: root.gaugeStroke
            height: root.gaugeStroke
            radius: Appearance.rounding.full
            color: Appearance.colors.colSecondary
            visible: root.arcs.stopVisible
            x: gauge.width / 2 + root.gaugeRadius * Math.cos(endAngle) - width / 2
            y: gauge.height / 2 + root.gaugeRadius * Math.sin(endAngle) - height / 2
        }

        Column {
            anchors.centerIn: parent

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 2

                Text {
                    text: root.occupancyKnown ? Math.round(root.shownOccupancy * 100) : "—"
                    font.family: Appearance.font.family.main
                    font.pixelSize: 36
                    color: root.occupancyWarning ? Appearance.colors.colError : Appearance.colors.colOnLayer2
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
                    visible: root.occupancyKnown
                    font.family: Appearance.font.family.main
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colSubtext
                    anchors.bottom: parent.bottom
                    // Lines the unit up with the figure's digits.
                    anchors.bottomMargin: 6
                }
            }

            Text {
                text: "used"
                anchors.horizontalCenter: parent.horizontalCenter
                font.family: Appearance.font.family.main
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colSubtext
            }
        }
    }

    Column {
        anchors.left: gauge.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            text: "Root filesystem"
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
        }

        Text {
            text: ResourceUsage.formatBytes(ResourceUsage.diskUsedBytes)
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.larger
            color: Appearance.colors.colOnLayer2
        }

        Text {
            text: `of ${ResourceUsage.formatBytes(ResourceUsage.diskTotalBytes)}`
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
        }

        // Not total minus used, because filesystems reserve blocks that ordinary users cannot
        // spend.
        Text {
            text: `${ResourceUsage.formatBytes(ResourceUsage.diskAvailableBytes)} free`
            topPadding: 10
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer2
        }
    }
}
