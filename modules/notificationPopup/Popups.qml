import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services

PanelWindow {
    id: root
    visible: popups.cards.length > 0 && !Notifications.controlCenterOpen
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null

    WlrLayershell.namespace: "quickshell-notification-popups"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusiveZone: 0

    anchors {
        top: true
        right: true
    }

    color: "transparent"

    // Fixed, because a layer surface resizes too slowly to follow the cards. The width leaves room
    // for a card swiped to the left, and the mask lets clicks through everywhere else.
    implicitWidth: 670
    implicitHeight: 860

    mask: Region {
        item: popups
    }

    PopupCards {
        id: popups
        x: parent.width - width - 13
        y: 13
        width: 390
        height: implicitHeight
    }
}
