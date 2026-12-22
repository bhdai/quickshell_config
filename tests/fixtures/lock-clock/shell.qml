import Quickshell
import QtQuick
import qs.modules.lock

/**
 * Builds the clock offscreen and walks it through four times on a wide and a narrow output. It
 * sits in a window because a positioner only lays out its children on a polish pass, and an
 * item no window owns is never polished.
 */
ShellRoot {
    FloatingWindow {
        implicitWidth: 1920
        implicitHeight: 1080
        visible: true

        LockClock {
            id: clock

            availableWidth: 1920
        }

        Timer {
            interval: 500
            running: true
            onTriggered: {
                // Assigning the text drops its binding to the clock service, so the walk can
                // set the time.
                const time = clock.children[0];
                const date = clock.children[1];

                for (const width of [1920, 1280]) {
                    clock.availableWidth = width;
                    const widths = ["11:11", "08:48", "23:59", "10:00"].map(sample => {
                        time.text = sample;
                        return Math.round(time.width * 100);
                    });

                    console.log(`LOCK_CLOCK output=${width} size=${time.font.pixelSize} tracking=${Math.round(time.font.letterSpacing)} leading=${time.lineHeight} gap=${clock.spacing} date=${date.font.pixelSize} render=${time.renderType} widths=${widths.join(",")}`);
                }

                Qt.quit();
            }
        }
    }
}
