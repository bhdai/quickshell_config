import Quickshell
import QtQuick
import qs.modules.bar

/**
 * Builds the workspace indicator offscreen and checks that the dots survive a change to the
 * data behind them. A Repeater over an array model does not diff, so rebuilt delegates would
 * restart at `opacity: 0` and the whole row would blink. `specialName` is the trigger because
 * it is the only model input reachable without a compositor.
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
            // 0,0, which would leave the widget permanently hovered.
            x: 200
            y: 40
            screen: window.screen
        }

        // Delegates past the row's end are built and kept, so `visible` is what counts. The
        // width filter excludes the pill and the Repeater.
        function slots(): var {
            const row = indicator.children[0];
            const found = [];
            for (let i = 0; i < row.children.length; ++i) {
                const child = row.children[i];
                if (child.width === indicator.dotWidth && child.visible)
                    found.push(child);
            }
            return found;
        }

        Timer {
            interval: 400
            running: true
            onTriggered: {
                const settled = window.slots();
                // A rebuilt delegate is a new QObject with an empty objectName. Comparing JS
                // references to possibly destroyed objects would be ambiguous.
                for (let i = 0; i < settled.length; ++i)
                    settled[i].objectName = `slot-${i}`;

                console.log(`SETTLED ${settled.length}`);
                console.log(`SETTLED_OPACITY ${settled.map(slot => slot.opacity).join(",")}`);

                indicator.specialName = "special:probe";
                sampled.start();
            }
        }

        // Well inside the 200 ms delegate fade, so a rebuilt row is still visibly fading.
        Timer {
            id: sampled

            interval: 60
            onTriggered: {
                const now = window.slots();
                const survivors = now.filter(slot => slot.objectName !== "").length;

                console.log(`AFTER ${now.length}`);
                console.log(`SURVIVORS ${survivors}`);
                // Proves the binding re-ran, so a pass means the delegates were reused.
                console.log(`MODEL_SPECIAL ${indicator.workspaceRow.special.name}`);
                console.log(`AFTER_OPACITY ${now.map(slot => slot.opacity.toFixed(3)).join(",")}`);
                Qt.quit();
            }
        }
    }
}
