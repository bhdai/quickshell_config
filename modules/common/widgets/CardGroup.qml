import qs.modules.common
import QtQuick
import QtQuick.Layouts

/**
 * Material 3 grouped list: a column of cards shaped to read as one box. The group's outer
 * corners get `outerRadius` and corners facing a neighbour get `innerRadius`.
 *
 * Children must expose the four per-corner radius properties, as Rectangle and RippleButton
 * do. Hidden children are skipped, and the shaping re-runs when visibility changes.
 */
ColumnLayout {
    id: root

    property real outerRadius: Appearance.rounding.normal
    property real innerRadius: 4

    spacing: 3

    function shapeChildren(): void {
        const shown = [];
        for (let i = 0; i < root.children.length; ++i) {
            if (root.children[i].visible)
                shown.push(root.children[i]);
        }
        for (let i = 0; i < shown.length; ++i) {
            const top = i === 0 ? root.outerRadius : root.innerRadius;
            const bottom = i === shown.length - 1 ? root.outerRadius : root.innerRadius;
            shown[i].topLeftRadius = top;
            shown[i].topRightRadius = top;
            shown[i].bottomLeftRadius = bottom;
            shown[i].bottomRightRadius = bottom;
        }
    }

    Component.onCompleted: {
        for (let i = 0; i < root.children.length; ++i)
            root.children[i].visibleChanged.connect(root.shapeChildren);
        root.shapeChildren();
    }
}
