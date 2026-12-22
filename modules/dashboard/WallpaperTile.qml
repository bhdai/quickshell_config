import QtQuick
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import "dashboard_metrics.js" as Metrics

/**
 * One library thumbnail. `applied` follows what the service has committed rather than what was
 * clicked, because decoding takes time and can fail.
 */
Item {
    id: root

    required property int tileIndex
    required property string path

    signal focusClaimed(int tileIndex, string tilePath)
    signal moveRequested(string direction)
    signal tabRequested()

    readonly property bool applied: root.path.length > 0 && root.path === Wallpaper.wallpaper
    readonly property bool pending: root.path.length > 0 && root.path === Wallpaper.pendingPath

    width: Metrics.CELL_W
    height: Metrics.CELL_H

    function activate(): void {
        Wallpaper.set(root.path);
    }

    onActiveFocusChanged: {
        if (root.activeFocus)
            root.focusClaimed(root.tileIndex, root.path);
    }

    Keys.priority: Keys.BeforeItem
    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Left:
            root.moveRequested("left");
            break;
        case Qt.Key_Right:
            root.moveRequested("right");
            break;
        case Qt.Key_Up:
            root.moveRequested("up");
            break;
        case Qt.Key_Down:
            root.moveRequested("down");
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            root.activate();
            break;
        case Qt.Key_Tab:
        case Qt.Key_Backtab:
            root.tabRequested();
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: Appearance.rounding.small
        color: Appearance.colors.colLayer2

        Image {
            anchors.fill: parent
            source: Qt.resolvedUrl(root.path)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            // Both dimensions are set so that a large image decodes to a cell-sized texture.
            // Doubled to stay sharp on scaled outputs.
            sourceSize.width: Metrics.CELL_W * 2
            sourceSize.height: Metrics.CELL_H * 2
        }

        Rectangle {
            anchors.fill: parent
            // The opaque base colour, because the layer role's own transparency would compound
            // with this opacity.
            color: Appearance.colors.colLayer0Base
            opacity: root.pending ? 0.55 : pointer.containsMouse ? 0.2 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.animation.elementMove.duration
                    easing.type: Appearance.animation.elementMove.type
                }
            }
        }

        MaterialSymbol {
            anchors.centerIn: parent
            visible: root.pending
            text: "hourglass_empty"
            iconSize: 24
            color: Appearance.colors.colOnLayer0
        }
    }

    // The committed wallpaper may be outside the library, in which case no tile shows this
    // ring.
    Rectangle {
        anchors.fill: parent
        visible: root.applied
        radius: Appearance.rounding.small
        color: "transparent"
        border.width: 3
        border.color: Appearance.colors.colPrimary
    }

    Rectangle {
        anchors.fill: parent
        visible: root.activeFocus
        radius: Appearance.rounding.small
        color: "transparent"
        border.width: 2
        border.color: Appearance.colors.colSecondary
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.forceActiveFocus();
            root.activate();
        }
    }
}
