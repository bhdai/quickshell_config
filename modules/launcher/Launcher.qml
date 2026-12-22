import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services

// The window is always instantiated and toggled through `visible`, so opening does not rebuild
// the component tree and focus reaches the search input immediately.
Scope {
    id: root

    property bool isOpen: false
    property int desiredPanelWidth: 500
    property int desiredPanelHeight: 700

    PanelWindow {
        id: launcherPanel
        visible: root.isOpen

        exclusiveZone: 0
        implicitWidth: root.desiredPanelWidth
        implicitHeight: Math.min(root.desiredPanelHeight, searchWidget.implicitHeight + 40)

        WlrLayershell.namespace: "quickshell:launcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        color: "transparent"

        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }

        HyprlandFocusGrab {
            id: grab
            windows: [launcherPanel]
            active: root.isOpen
            onCleared: () => {
                if (!active) {
                    root.isOpen = false;
                }
            }
        }

        Item {
            anchors.fill: parent

            SearchWidget {
                id: searchWidget
                anchors.centerIn: parent
                width: root.desiredPanelWidth - 40

                onClose: {
                    root.isOpen = false;
                }

                Keys.onEscapePressed: {
                    root.isOpen = false;
                }

                Keys.onDownPressed: (event) => {
                    event.accepted = false;
                }

                Keys.onUpPressed: (event) => {
                    event.accepted = false;
                }
            }

            Keys.onEscapePressed: {
                root.isOpen = false;
            }

            focus: true
            Keys.forwardTo: [searchWidget]
        }

        // Reset on close: the results stay bound while hidden, so a query left behind would
        // rebuild them on every clipboard change.
        onVisibleChanged: {
            if (visible)
                searchWidget.focusSearchInput();
            else
                searchWidget.cancelSearch();
        }
    }

    // Avoids the process spawn of `qs ipc call`.
    // Bound in Hyprland via: hl.dsp.global("quickshell:launcherToggle")
    GlobalShortcut {
        appid: "quickshell"
        name: "launcherToggle"
        onPressed: root.isOpen = !root.isOpen
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.isOpen = !root.isOpen;
        }

        function open(): void {
            root.isOpen = true;
        }

        function close(): void {
            root.isOpen = false;
        }
    }
}
