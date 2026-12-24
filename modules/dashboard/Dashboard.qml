import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.modules.common.widgets
import "dashboard_metrics.js" as Metrics

/**
 * The dashboard's window, focus grab, current destination and `dashboard` IPC target.
 */
Scope {
    id: root

    property bool isOpen: false
    readonly property var tabs: [
        { key: "dashboard", label: "Dashboard", icon: "dashboard" },
        { key: "wallpaper", label: "Wallpaper", icon: "wallpaper" },
        { key: "performance", label: "Performance", icon: "speed" }
    ]
    property string currentTab: "dashboard"

    // Opening from the bar always lands on Dashboard, whatever an earlier IPC call selected.
    function toggle(): void {
        if (root.isOpen) {
            root.isOpen = false;
            return;
        }
        root.currentTab = "dashboard";
        root.isOpen = true;
    }

    function knows(tab: string): bool {
        return root.tabs.some(destination => destination.key === tab);
    }

    onIsOpenChanged: {
        if (root.isOpen)
            Weather.refreshIfStale();
    }

    Loader {
        id: popupLoader
        active: root.isOpen

        sourceComponent: PanelWindow {
            id: popupPanel
            visible: root.isOpen

            exclusiveZone: 0
            // Fixed at the size of the largest destination, so that the card resizes inside a
            // surface that never does. See WINDOW_W in dashboard_metrics.js.
            implicitWidth: Metrics.WINDOW_W
            implicitHeight: Metrics.WINDOW_H

            WlrLayershell.namespace: "quickshell:dashboard"
            color: "transparent"

            anchors {
                top: true
            }

            HyprlandFocusGrab {
                windows: [popupPanel]
                active: popupLoader.active
                onCleared: () => {
                    if (!active)
                        root.isOpen = false;
                }
            }

            // Clicks outside the card fall through to whatever is below, which clears the focus
            // grab and closes the dashboard.
            mask: Region {
                item: cardBounds
            }

            DashboardCard {
                id: card
                // Anchored to the top because centring would also move the card vertically
                // while its height animates.
                anchors.top: parent.top
                anchors.topMargin: Metrics.MARGIN
                anchors.horizontalCenter: parent.horizontalCenter
                tabs: root.tabs
                currentTab: root.currentTab
                onTabSelected: tab => root.currentTab = tab
                transformOrigin: Item.Top
            }

            // Anchors ignore scale, so this keeps the card's final geometry while it animates.
            Item {
                id: cardBounds
                anchors.fill: card
            }

            PopupMotion {
                target: card
                startScale: 0.9
            }
        }
    }

    // Outcomes are returned as strings because `qs ipc call` does not distinguish a missing
    // target from a handler that failed.
    IpcHandler {
        target: "dashboard"

        function toggle(): string {
            root.toggle();
            return root.isOpen ? "opened " + root.currentTab : "closed";
        }

        function open(tab: string): string {
            const canonicalTab = tab === "calendar" ? "dashboard" : tab;
            if (!root.knows(canonicalTab))
                return "unknown tab: " + tab;
            root.currentTab = canonicalTab;
            root.isOpen = true;
            return "opened " + canonicalTab;
        }

        function close(): string {
            root.isOpen = false;
            return "closed";
        }
    }
}
