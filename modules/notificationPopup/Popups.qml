import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.modules.common

PanelWindow {
    id: root
    visible: Notifications.popupList.length > 0 && !Notifications.controlCenterOpen
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null

    WlrLayershell.namespace: "quickshell-notification-popups"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusiveZone: 0

    anchors {
        top: true
        right: true
    }

    color: "transparent"

    implicitWidth: 400
    implicitHeight: popupListView.contentHeight + 26

    // Makes the window click-through except over the popups.
    mask: Region {
        item: popupListView
    }

    ListView {
        id: popupListView
        anchors.fill: parent
        anchors.margins: 13
        spacing: 10

        implicitHeight: contentHeight

        // Keeps the delegates of the popups already showing when another arrives or expires.
        model: ScriptModel {
            values: Notifications.popupList
        }
        interactive: false

        delegate: NotificationPopup {
            required property var modelData
            notif: modelData
            width: popupListView.width
        }

        add: Transition {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1.0
                duration: 250
            }
            NumberAnimation {
                property: "scale"
                from: 0.9
                to: 1.0
                duration: 250
            }
        }
        remove: Transition {
            NumberAnimation {
                property: "opacity"
                from: 1.0
                to: 0
                duration: 250
            }
            NumberAnimation {
                property: "scale"
                from: 1.0
                to: 0.9
                duration: 250
            }
        }
    }
}
