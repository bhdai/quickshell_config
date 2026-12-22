pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "KeyboardLayoutParse.js" as KeyboardLayoutParse

/**
 * The keyboard layout Hyprland is currently applying, as its xkb code ("us"), or "" until a query
 * has answered and after one fails.
 *
 * Quickshell.Hyprland 0.3.0 exposes no keyboard model, so the value comes from `hyprctl devices`.
 * Callers call `refresh()` when they are about to show it; later switches arrive as events.
 */
Singleton {
    id: root

    property string layout: ""

    function refresh(): void {
        devicesProc.running = true;
    }

    Process {
        id: devicesProc

        command: ["hyprctl", "devices", "-j"]
        environment: ({
                LANG: "C",
                LC_ALL: "C"
            })
        stdout: StdioCollector {
            onStreamFinished: root.layout = KeyboardLayoutParse.activeLayout(text)
        }
    }

    Connections {
        target: Hyprland

        // The event carries the long xkb description ("English (US)") rather than the code, so it
        // only triggers a re-read.
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "activelayout")
                root.refresh();
        }
    }
}
