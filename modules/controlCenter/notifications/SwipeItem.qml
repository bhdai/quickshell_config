import QtQuick
import qs.modules.common

/**
 * Holds one card of a stack and lets it be swiped away with a drag, a two-finger horizontal scroll
 * or a middle click. The card resists and tugs its neighbours until it detaches; then they spring
 * back and it follows the pointer.
 *
 * Takes a single child, whose implicit height it follows. `dismissed` and `folded` come after the
 * animation, once the item takes no space, and the owner is expected to remove it then.
 */
Item {
    id: root

    default property alias content: holder.data
    required property SwipeStack stack
    // The position in the stack, which decides who counts as a neighbour.
    required property int slot
    property real gap: 8
    property bool swipeEnabled: true
    // Slides in on creation.
    property bool arrives: false
    // Shrinks away in place, and comes back if this is unset in time.
    property bool folding: false
    // Flies out in turn with the rest of the stack, keeping its space and emitting nothing.
    property bool sweeping: false
    // From 0 to 1 as the card leaves the stack.
    property real lift: held || leaving ? 1 : 0
    signal dismissed
    signal folded

    readonly property Item card: holder.children.length > 0 ? holder.children[0] : null
    readonly property bool held: stack.active && stack.slot === slot
    property bool leaving: false
    property int direction: 1
    // The share of its space that the item takes.
    property real presence: 1
    property real slide: 0

    implicitHeight: Math.max(0, ((card?.implicitHeight ?? 0) + gap) * presence)
    z: held || leaving ? 1 : 0

    Behavior on lift {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    component SpatialAnimation: NumberAnimation {
        target: root
        duration: 400
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.animation.expressiveDefaultSpatial
    }

    function dismiss(direction: int): void {
        if (root.leaving)
            return;
        root.direction = direction;
        root.leaving = true;
        exit.start();
    }

    function release(velocity: real): void {
        const dismisses = root.stack.detached || Math.abs(velocity) > 900;
        const direction = (root.stack.distance || velocity) > 0 ? 1 : -1;
        root.stack.end();
        if (dismisses)
            root.dismiss(direction);
    }

    Component.onCompleted: {
        if (!root.arrives)
            return;
        root.presence = 0;
        root.slide = 140;
        enter.start();
    }

    onFoldingChanged: {
        if (root.folding) {
            enter.stop();
            fold.start();
        } else {
            fold.stop();
            enter.start();
        }
    }

    onSweepingChanged: {
        if (root.sweeping) {
            sweepDelay.start();
        } else {
            sweepDelay.stop();
            root.leaving = exit.running;
        }
    }

    ParallelAnimation {
        id: enter
        SpatialAnimation { property: "presence"; to: 1 }
        SpatialAnimation { property: "slide"; to: 0; duration: 480 }
    }

    SequentialAnimation {
        id: fold
        PauseAnimation { duration: 120 }
        SpatialAnimation { property: "presence"; to: 0; duration: 320 }
        ScriptAction { script: root.folded() }
    }

    SequentialAnimation {
        id: exit
        PauseAnimation { duration: 130 }
        SpatialAnimation { property: "presence"; to: 0 }
        ScriptAction { script: root.dismissed() }
    }

    Timer {
        id: sweepDelay
        interval: 1 + Math.min(root.slot, 9) * 45
        onTriggered: {
            root.direction = 1;
            root.leaving = true;
        }
    }

    Item {
        id: holder
        width: root.width
        height: root.card?.implicitHeight ?? 0
        x: {
            if (root.leaving)
                return root.direction * (root.width + 80);
            if (!root.stack.active)
                return 0;
            if (root.held)
                return root.stack.distance * (root.stack.detached ? 1 : 0.4);
            const steps = Math.abs(root.stack.slot - root.slot);
            if (root.stack.detached || steps > 2)
                return 0;
            return root.stack.distance * (steps === 1 ? 0.14 : 0.05);
        }
        opacity: root.leaving || root.folding ? 0 : 1 - Math.min(0.6, Math.max(0, Math.abs(x) - 60) / root.width)
        scale: root.folding ? 0.85 : 1
        transform: Translate { x: root.slide }

        Behavior on x {
            SpringAnimation { spring: 4.5; damping: 0.32; epsilon: 0.2 }
        }
        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }
        Behavior on scale {
            NumberAnimation { duration: 220; easing.type: Easing.InOutCubic }
        }
    }

    DragHandler {
        // The holder moves by its own rules, so the handler only reports.
        target: null
        enabled: root.swipeEnabled && !root.leaving
        yAxis.enabled: false

        // Read while dragging, because it is already reset when the drag ends.
        property real velocity: 0

        onActiveChanged: {
            if (active) {
                velocity = 0;
                root.stack.begin(root.slot);
            } else if (root.held) {
                root.release(velocity);
            }
        }
        onActiveTranslationChanged: {
            if (!active)
                return;
            velocity = centroid.velocity.x;
            root.stack.move(activeTranslation.x);
        }
    }

    WheelHandler {
        enabled: root.swipeEnabled && !root.leaving
        orientation: Qt.Horizontal
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

        onWheel: event => {
            const dx = event.pixelDelta.x || event.angleDelta.x / 4;
            const dy = event.pixelDelta.y || event.angleDelta.y / 4;
            // Mostly vertical, so it belongs to the list.
            if (!root.held && Math.abs(dy) >= Math.abs(dx)) {
                event.accepted = false;
                return;
            }
            if (Date.now() < root.stack.quietUntil)
                return;
            if (!root.held)
                root.stack.begin(root.slot);
            root.stack.move(root.stack.distance + dx);
            scrollEnd.restart();
        }
    }

    // Wheel events do not say when the fingers lift.
    Timer {
        id: scrollEnd
        interval: 140
        onTriggered: {
            if (!root.held)
                return;
            if (root.stack.detached)
                root.stack.quietUntil = Date.now() + 700;
            root.release(0);
        }
    }

    TapHandler {
        enabled: root.swipeEnabled
        acceptedButtons: Qt.MiddleButton
        onTapped: root.dismiss(1)
    }
}
