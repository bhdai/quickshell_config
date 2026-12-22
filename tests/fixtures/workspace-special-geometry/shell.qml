import Quickshell
import QtQuick
import qs.modules.bar

/**
 * Measures the workspace indicator's width with and without a special workspace raised. The
 * overlay is drawn over the row, so the width must not change. The blur runs for a while before
 * the measurement to catch a `MultiEffect` failing over an animating subtree. Only geometry is
 * asserted, because an offscreen grab drops effect-backed drawing.
 */
ShellRoot {
    FloatingWindow {
        id: window

        implicitWidth: 400
        implicitHeight: 100
        visible: true

        WorkspaceIndicator {
            id: indicator

            // Held off the origin because the offscreen platform parks a synthetic cursor at
            // 0,0. Hovering the widget is the peek, which would suppress the blur.
            x: 200
            y: 40
            screen: window.screen
        }

        property real restingWidth: 0

        // With no Hyprland to answer, the row rests at its five-slot floor.
        Timer {
            interval: 400
            running: true
            onTriggered: {
                window.restingWidth = indicator.implicitWidth;
                // The property the `activespecial` handler writes.
                indicator.specialName = "special";
                blurred.start();
            }
        }

        // Long enough for the 200 ms reveal to finish.
        Timer {
            id: blurred

            interval: 500
            onTriggered: {
                console.log(`RESTING ${Math.round(window.restingWidth)}`);
                console.log(`RAISED ${Math.round(indicator.implicitWidth)}`);
                console.log(`REVEAL ${indicator.specialReveal}`);
                Qt.quit();
            }
        }
    }
}
