import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions
import qs.modules.dashboard

Scope {
    id: bar

    // One dashboard for the session, because it owns an IPC target.
    //
    // Not `id: dashboard`: TimeWidget has a property of that name, and an object's own
    // properties win over file ids, so `dashboard: dashboard` below would bind to itself
    // and stay null.
    Dashboard {
        id: dashboardPopup
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            switch (event.name) {
            case "openwindow":
            case "closewindow":
            case "movewindow":
            case "changefloatingmode":
                Hyprland.refreshToplevels();
                break;
            }
        }
    }

    // Stopgap for a Quickshell defect: the removal pass of Hyprland's startup snapshot deletes
    // workspaces created by events that arrive while the snapshot's reply is in flight.
    //
    // The two stages must not share a tick. refreshToplevels() is asynchronous and revives the
    // lost workspaces with `id = -1`; refreshWorkspaces() then fills in their real ids, but only
    // for entries that already exist, and the order of the two replies is not guaranteed.
    //
    // Delete both timers once upstream fixes the removal pass. The defect is present in
    // Quickshell v0.3.0 and on upstream master as of 2026-08-07.
    Timer {
        interval: 2000
        running: true
        onTriggered: {
            Hyprland.refreshToplevels();
            workspaceIdBackfill.start();
        }
    }

    Timer {
        id: workspaceIdBackfill
        interval: 500
        onTriggered: Hyprland.refreshWorkspaces()
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            color: "transparent"
            implicitHeight: 40

            WlrLayershell.namespace: "quickshell:bar"

            Rectangle {
                anchors.fill: parent
                color: Appearance.colors.colBarBackground

                RowLayout {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    anchors.leftMargin: 5

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.leftMargin: 7
                        Layout.rightMargin: 7
                        text: "󰣇"
                        color: Appearance.colors.colArchBlue
                        font.bold: true
                        font.pixelSize: 20
                    }
                    WorkspaceIndicator {
                        screen: modelData
                    }
                    ActiveWindow {}
                }

                RowLayout {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    TimeWidget {
                        dashboard: dashboardPopup
                    }
                }

                RowLayout {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.rightMargin: 5
                    spacing: 8

                    Media {}
                    Resources {}

                    SysTray {}
                    StatusIcons {}
                    BatteryIndicator {}
                    PowerButton {}
                }
            }
        }
    }
}
