import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls

/**
 * Material 3 switch that can be clicked or dragged.
 *
 * The caller binds `checked` and handles `toggled()` by writing to the source of that binding.
 * The control never assigns `checked` itself: QtQuick.Controls does so on release while
 * `checkable`, which would drop the caller's binding.
 *
 * A drag moves only the handle and reports `toggled()` only if released on the opposite side.
 * The handle then stays there until the caller's write arrives, since that may be a device
 * round-trip, and returns if it never does.
 */
Switch {
    id: root

    checkable: false

    // 0 at the off end, 1 at the on end. Switch's own `position` is final and is driven by the
    // toggling this control avoids.
    readonly property real handlePosition: (dragArea.dragging || dragArea.settling) ? dragArea.dragPosition : (root.checked ? 1 : 0)
    readonly property real handleTravel: 20

    implicitWidth: 52
    implicitHeight: 32
    padding: 0

    // Reached by keyboard only: dragArea takes every pointer press.
    onClicked: root.toggled()

    onCheckedChanged: dragArea.settling = false

    // Both glyphs exist at once so they can cross-fade.
    component HandleIcon: MaterialSymbol {
        anchors.centerIn: parent
        iconSize: 16

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.expressiveEffects
            }
        }
    }

    indicator: Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Appearance.colors.colPrimary : Appearance.colors.colSurfaceContainerHighest
        // The border keeps its width when checked so the outline crossfades into the fill instead
        // of disappearing abruptly.
        border.width: 2
        border.color: root.checked ? Appearance.colors.colPrimary : Appearance.colors.colOutline

        Behavior on color {
            ColorAnimation {
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.expressiveEffects
            }
        }

        Behavior on border.color {
            ColorAnimation {
                duration: 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.expressiveEffects
            }
        }

        Rectangle {
            id: handle
            // M3 centres the handle at 16 (off) and 36 (on) from the track's left edge.
            width: 24
            height: width
            radius: width / 2
            color: root.checked ? Appearance.colors.colOnPrimary : Appearance.colors.colOutline
            anchors.verticalCenter: parent.verticalCenter
            x: 4 + root.handlePosition * root.handleTravel

            Behavior on x {
                // Animating a dragged handle would make it lag behind the pointer.
                enabled: !dragArea.dragging

                NumberAnimation {
                    duration: 200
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

            HandleIcon {
                text: "check"
                color: Appearance.colors.colOnPrimaryContainer
                opacity: root.checked ? 1 : 0
            }

            HandleIcon {
                text: "close"
                color: Appearance.colors.colSurfaceContainerHighest
                opacity: root.checked ? 0 : 1
            }
        }
    }

    contentItem: Item {}

    MouseArea {
        id: dragArea

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor

        property bool dragging: false
        // Held from the release of a committing drag until the caller writes `checked` back.
        property bool settling: false
        property real dragPosition: 0
        property real startPosition: 0
        property real pressX: 0

        onPressed: mouse => {
            dragArea.pressX = mouse.x;
            // Not derived from `checked`, because a previous drag may still be settling and the
            // handle would jump on contact.
            dragArea.startPosition = root.handlePosition;
        }

        onPositionChanged: mouse => {
            // The platform's 10px drag threshold is half of this handle's travel, so short drags
            // would be taken for taps.
            if (!dragArea.dragging && Math.abs(mouse.x - dragArea.pressX) < 2)
                return;
            dragArea.settling = false;
            dragArea.dragging = true;
            const travelled = (mouse.x - dragArea.pressX) / root.handleTravel;
            dragArea.dragPosition = Math.max(0, Math.min(1, dragArea.startPosition + travelled));
        }

        onReleased: {
            if (!dragArea.dragging) {
                root.toggled();
                return;
            }
            const landedChecked = dragArea.dragPosition >= 0.5;
            dragArea.dragging = false;
            if (landedChecked === root.checked)
                return;
            dragArea.dragPosition = landedChecked ? 1 : 0;
            dragArea.settling = true;
            root.toggled();
        }

        onCanceled: {
            dragArea.dragging = false;
            dragArea.settling = false;
        }

        Timer {
            // Returns the handle if the caller never writes back. Long enough to cover a slow
            // round-trip such as BlueZ powering up.
            interval: 2000
            running: dragArea.settling
            onTriggered: dragArea.settling = false
        }
    }
}
