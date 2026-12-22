import Quickshell
import QtQuick
import qs.modules.bar

/**
 * Runs the real indicator offscreen against the running Hyprland while the harness opens a
 * window on an empty workspace, and reports whether the existing slots survive the row growing.
 * It samples repeatedly because the 200 ms entry fade of a rebuilt slot could fall between
 * single readings.
 */
ShellRoot {
    id: root

    WorkspaceIndicator {
        id: indicator

        // Held off the origin because the offscreen platform parks a synthetic cursor at 0,0,
        // which would leave the widget permanently hovered.
        x: 200
        y: 40
        screen: Quickshell.screens[0]
    }

    // Slots past the row's end are built and kept, so `visible` is what counts. The width
    // filter excludes the pill and the Repeater.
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

    property int stampedCount: 0
    property string last: ""

    Timer {
        interval: 1500
        running: true
        onTriggered: {
            const settled = root.slots();
            // A rebuilt delegate is a new QObject with an empty objectName. Comparing JS
            // references to possibly destroyed objects would be ambiguous.
            for (let i = 0; i < settled.length; ++i)
                settled[i].objectName = `stamped-${i}`;

            root.stampedCount = settled.length;
            console.log(`STAMPED ${settled.length}`);
            sampler.start();
        }
    }

    Timer {
        id: sampler

        interval: 16
        repeat: true
        onTriggered: {
            const now = root.slots();
            const survivors = now.filter(slot => slot.objectName !== "");
            const faded = survivors.filter(slot => slot.opacity < 0.999).length;
            const line = `count=${now.length} survivors=${survivors.length} faded=${faded}`;

            if (line !== root.last) {
                root.last = line;
                console.log(`SAMPLE ${line}`);
            }
        }
    }
}
