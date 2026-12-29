import QtQuick
import QtQuick.Shapes

/**
 * The Material 3 Expressive "cookie": a circle with `lobes` soft bumps. An `amplitude` of 0 is a
 * plain circle, so animating it morphs one into the other.
 */
Shape {
    id: root

    property int lobes: 9
    property real amplitude: 0.06
    property color color: "transparent"

    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: -1
        fillColor: root.color

        PathPolyline {
            path: {
                const points = [];
                const radius = Math.min(root.width, root.height) / 2;
                for (let i = 0; i <= 120; i++) {
                    const angle = i / 120 * 2 * Math.PI;
                    const distance = radius * (1 - root.amplitude + root.amplitude * Math.cos(root.lobes * angle));
                    points.push(Qt.point(root.width / 2 + distance * Math.sin(angle), root.height / 2 - distance * Math.cos(angle)));
                }
                return points;
            }
        }
    }
}
