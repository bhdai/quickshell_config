import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import "ButtonGroupLayout.js" as ButtonGroupLayout

/**
 * A row of equal-width buttons in which a held button grows into its neighbours' space.
 *
 * Children read their width from `buttonWidths` (indexed by child order) and report a press
 * by writing their own index to `clickIndex`, or -1 on release. `GroupButton` does both.
 *
 * The bounce is one progress value animated here rather than per button, because the
 * allocator can only keep the row's width exact if it computes every frame.
 */
Rectangle {
    id: root
    default property alias data: rowLayout.data
    property real spacing: 5
    property real padding: 0
    property alias clickIndex: rowLayout.clickIndex
    property alias visibleChildCount: rowLayout.visibleChildCount

    topLeftRadius: 12
    bottomLeftRadius: 12
    topRightRadius: 12
    bottomRightRadius: 12

    color: "transparent"
    implicitHeight: rowLayout.implicitHeight + padding * 2

    children: [
        RowLayout {
            id: rowLayout
            anchors.fill: parent
            anchors.margins: root.padding
            spacing: root.spacing

            property int clickIndex: -1

            // Outlives clickIndex so that a release animates back down instead of snapping.
            property int heldIndex: -1
            property real pressProgress: 0

            onClickIndexChanged: {
                if (clickIndex >= 0)
                    heldIndex = clickIndex;
                pressProgress = clickIndex >= 0 ? 1 : 0;
            }

            Behavior on pressProgress {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animation.expressiveFastSpatial
                }
            }

            property int visibleChildCount: {
                let count = 0;
                for (let i = 0; i < children.length; ++i) {
                    if (children[i].visible)
                        count++;
                }
                return count;
            }

            readonly property real pressGrowth: {
                if (heldIndex < 0 || heldIndex >= children.length)
                    return 0;
                const held = children[heldIndex];
                return Math.max(0, (held.clickedWidth ?? 0) - (held.baseWidth ?? 0));
            }

            readonly property var buttonWidths: {
                const visibility = [];
                for (let i = 0; i < children.length; ++i)
                    visibility.push(children[i].visible);
                return ButtonGroupLayout.allocateWidths(visibility, width, spacing, heldIndex, pressGrowth * pressProgress);
            }
        }
    ]
}
