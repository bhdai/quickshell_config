import QtQuick
import QtQuick.Shapes
import qs.modules.common
import qs.modules.common.functions
import qs.services
import "timeseries_plot.js" as Plot

/**
 * Plots one or two `ResourceUsage.history` roles over the ring's window. The caller supplies
 * the scale, because a plot that rescaled itself would make a change of scale look like a
 * change in the metric.
 */
Item {
    id: root

    // Role names on a `ResourceUsage.history` row. An empty secondary role draws one series.
    required property string primaryRole
    property string secondaryRole: ""
    property color primaryColor: Appearance.colors.colPrimary
    property color secondaryColor: Appearance.colors.colTertiary
    property string primaryKey: ""
    property string secondaryKey: ""
    // Shown on each key. A caller that sets these should say what they are in `windowLabel`.
    property string primaryValue: ""
    property string secondaryValue: ""
    property string windowLabel: "Last 60 seconds"

    // The top of the scale, in the roles' own units.
    property real maximum: 1
    // Set this when the ceiling moves, so that a rescale is visible. A fixed percentage scale
    // needs no label.
    property string ceilingLabel: ""

    property real strokeWidth: 2

    readonly property bool collecting: ResourceUsage.history.count < Plot.MIN_SAMPLES

    property var primaryLines: []
    property var primaryAreas: []
    property var secondaryLines: []

    function readSeries(role: string): var {
        const values = [];
        for (let index = 0; index < ResourceUsage.history.count; index++)
            values.push(ResourceUsage.history.get(index)[role]);
        return values;
    }

    function polylines(segments: var): var {
        return segments.map(segment => segment.map(point => Qt.point(point.x, point.y)));
    }

    function rebuild(): void {
        if (root.collecting || body.width <= 0 || body.height <= 0) {
            root.primaryLines = [];
            root.primaryAreas = [];
            root.secondaryLines = [];
            return;
        }

        const segments = Plot.seriesSegments(root.readSeries(root.primaryRole), root.maximum, ResourceUsage.historyCapacity, body.width, body.height);
        root.primaryLines = root.polylines(segments);
        root.primaryAreas = root.polylines(segments.map(segment => Plot.areaPolygon(segment, body.height)));
        root.secondaryLines = root.secondaryRole === "" ? [] : root.polylines(Plot.seriesSegments(root.readSeries(root.secondaryRole), root.maximum, ResourceUsage.historyCapacity, body.width, body.height));
    }

    onMaximumChanged: root.rebuild()
    onPrimaryRoleChanged: root.rebuild()
    onSecondaryRoleChanged: root.rebuild()
    Component.onCompleted: root.rebuild()

    Connections {
        target: ResourceUsage

        // At capacity the ring's count stops changing while its contents keep moving, so this
        // is the only signal that a sample has arrived.
        function onHistoryUpdated(): void {
            root.rebuild();
        }
    }

    Item {
        id: body

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: legend.top
        anchors.bottomMargin: 6
        // Leaves room for the half of the stroke that falls outside a reading at the maximum.
        anchors.topMargin: root.strokeWidth / 2

        onWidthChanged: root.rebuild()
        onHeightChanged: root.rebuild()

        Shape {
            anchors.fill: parent
            visible: !root.collecting
            preferredRendererType: Shape.CurveRenderer

            // First, so that the fill never covers the secondary line.
            ShapePath {
                strokeColor: "transparent"
                fillColor: ColorUtils.transparentize(root.primaryColor, 0.8)

                PathMultiline {
                    paths: root.primaryAreas
                }
            }

            ShapePath {
                strokeColor: root.primaryColor
                strokeWidth: root.strokeWidth
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathMultiline {
                    paths: root.primaryLines
                }
            }

            // Dashed to distinguish it from the primary by more than colour. Flat-capped
            // because round caps extend each dash and would close most of the gap.
            ShapePath {
                strokeColor: root.secondaryColor
                strokeWidth: root.strokeWidth
                fillColor: "transparent"
                strokeStyle: ShapePath.DashLine
                dashPattern: [4, 3]
                capStyle: ShapePath.FlatCap
                joinStyle: ShapePath.RoundJoin

                PathMultiline {
                    paths: root.secondaryLines
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.collecting
            text: "Collecting 60-second history…"
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
        }

        Text {
            anchors.top: parent.top
            anchors.right: parent.right
            visible: !root.collecting && root.ceilingLabel !== ""
            text: root.ceilingLabel
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.smallest
            color: Appearance.colors.colSubtext
        }
    }

    Item {
        id: legend

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        implicitHeight: caption.implicitHeight
        // Still takes up space while hidden, so that the plot area does not change size when
        // the second sample arrives.
        visible: !root.collecting

        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            PlotKey {
                text: root.primaryKey
                value: root.primaryValue
                color: root.primaryColor
            }

            PlotKey {
                text: root.secondaryKey
                value: root.secondaryValue
                color: root.secondaryColor
                dashed: true
            }
        }

        Text {
            id: caption

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: root.windowLabel
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
        }
    }
}
