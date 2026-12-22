pragma Singleton

import QtQuick
import Quickshell

/**
 * Tracks which tooltip is showing, since Material 3 allows only one at a time. Tooltips can
 * be separate Wayland surfaces, so they have no common parent to arbitrate between them.
 *
 * A tooltip calls `claim` when it wants to show and `release` when it stops.
 */
Singleton {
    id: root

    property var current: null

    /**
     * Dismisses the visible tooltip and makes `tooltip` the current one.
     *
     * Returns whether the caller should play its enter animation. It is false just after
     * another tooltip was visible, because sweeping the pointer along a row of icons would
     * otherwise start an animation per icon and finish none of them.
     */
    function claim(tooltip) {
        if (root.current === tooltip)
            return !handover.running;

        const previous = root.current;
        root.current = tooltip;
        if (previous !== null) {
            previous.dismiss();
            handover.restart();
        }
        return !handover.running;
    }

    function release(tooltip) {
        // A tooltip displaced by `claim` releases late and must not clear the incoming one.
        if (root.current !== tooltip)
            return;
        root.current = null;
        handover.restart();
    }

    Timer {
        id: handover
        interval: 250
    }
}
