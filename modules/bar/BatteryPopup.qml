import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.modules.common.widgets

Scope {
    id: root

    property bool isOpen: false
    required property var screen

    // Read ahead of the first open, or the charge targets would appear after the popup does.
    Component.onCompleted: ChargeLimit.refresh()

    onIsOpenChanged: {
        if (root.isOpen)
            ChargeLimit.refresh();
    }

    Loader {
        id: popupLoader
        active: root.isOpen

        sourceComponent: PanelWindow {
            id: popupPanel
            screen: root.screen
            visible: root.isOpen

            exclusiveZone: 0
            implicitWidth: 400
            implicitHeight: content.implicitHeight + content.anchors.margins * 2

            WlrLayershell.namespace: "quickshell:battery"
            color: "transparent"

            anchors {
                top: true
                right: true
            }

            HyprlandFocusGrab {
                windows: [popupPanel]
                // Released during the password prompt, which takes focus and would otherwise close
                // the popup before it can show the outcome.
                active: popupLoader.active && !ChargeLimit.pending
                onCleared: {
                    if (!ChargeLimit.pending)
                        root.isOpen = false;
                }
            }

            BatteryPopupContent {
                id: content
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 10
                transformOrigin: Item.TopRight
                focus: true
                Keys.onEscapePressed: root.isOpen = false
            }

            PopupMotion {
                target: content
            }
        }
    }
}
