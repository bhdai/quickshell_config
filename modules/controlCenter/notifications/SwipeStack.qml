import QtQuick

/// The swipe in progress in one stack of SwipeItems, shared so that the neighbours can react to it.
QtObject {
    id: root

    property int slot: -1
    property real distance: 0
    property bool active: false
    // Past the point where letting go dismisses.
    property bool detached: false
    // Until then, a touchpad's leftover momentum must not start on the next card.
    property double quietUntil: 0

    function begin(slot: int): void {
        root.slot = slot;
        root.distance = 0;
        root.detached = false;
        root.active = true;
    }

    // It re-attaches closer in than it detaches, so that it cannot flicker at the threshold.
    function move(distance: real): void {
        root.distance = distance;
        if (Math.abs(distance) > 110)
            root.detached = true;
        else if (Math.abs(distance) < 60)
            root.detached = false;
    }

    function end(): void {
        root.active = false;
        root.detached = false;
        root.distance = 0;
    }
}
