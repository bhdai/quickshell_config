import Quickshell
import QtQuick
import qs.modules.controlCenter

/**
 * Builds the control center's content and measures it as the showing panel changes. It uses
 * ControlCenterContent rather than ControlCenter.qml, which raises a layer surface. The panels
 * read live services that answer asynchronously, so each case waits for the panel's height to
 * settle, and the harness compares the numbers with each other rather than with fixed values.
 */
ShellRoot {
    FloatingWindow {
        id: window

        implicitWidth: 430
        implicitHeight: 900
        visible: true

        // The size ControlCenter.qml gives it: 430x900 less its 10px margins. Anchoring to the
        // window would measure whatever size the compositor chose and hide content that is a
        // few pixels short.
        ControlCenterContent {
            id: content

            width: 410
            height: 880
            availableHeight: height
        }

        function measure(label: string): void {
            const loader = content.bottomWindow;
            const panel = loader.item;
            console.log(`CC ${label} cardy=${Math.round(content.topWindow.y)}` + ` card=${Math.round(content.topWindow.height)} top=${Math.round(loader.y)}` + ` slot=${Math.round(loader.height)} asked=${Math.round(panel?.implicitHeight ?? -1)}` + ` max=${Math.round(content.maxPanelHeight)}` + ` notifications=${content.notificationCount}`);
        }

        // The container reads its height off a Loader with no item on the first pass, so an
        // opening animation is only visible on the very first frame.
        FrameAnimation {
            running: true

            onTriggered: {
                const loader = content.bottomWindow;
                console.log(`OPEN got=${Math.round(loader.height)}` + ` asked=${Math.round(loader.item?.implicitHeight ?? -1)}`);
                running = false;
            }
        }

        // A service that answers late changes the asking height, and the container follows it
        // with a 200ms animation.
        property real lastAsked: -1
        property int settled: 0

        function settledNow(): bool {
            const asked = content.bottomWindow.item?.implicitHeight ?? -1;
            settled = asked === lastAsked ? settled + 1 : 0;
            lastAsked = asked;
            return settled >= 2;
        }

        // Notifications are measured on the way in and on the way back, to catch a panel that
        // fails to give its height back.
        readonly property var cases: [
            {
                label: "notifications",
                panel: ""
            },
            {
                label: "wifi",
                panel: "wifi"
            },
            {
                label: "bluetooth",
                panel: "bluetooth"
            },
            {
                label: "closed",
                panel: ""
            }
        ]
        property int index: 0
        property int ticks: 0

        Timer {
            interval: 250
            running: true
            repeat: true

            onTriggered: {
                // Without this, a height that never settles would hit the outer timeout and be
                // reported as a shell that never loaded.
                if (++window.ticks > 80) {
                    console.log(`CC stuck at=${window.cases[window.index].label} asked=${window.lastAsked}`);
                    Qt.quit();
                    return;
                }

                if (!window.settledNow())
                    return;

                window.measure(window.cases[window.index].label);

                if (++window.index >= window.cases.length) {
                    Qt.quit();
                    return;
                }

                content.openPanel = window.cases[window.index].panel;
                window.settled = 0;
                window.lastAsked = -1;
            }
        }
    }
}
