import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.modules.common.widgets

Scope {
    id: root

    property bool isOpen: false
    property int desiredPanelWidth: 430
    // A ceiling, not a size: the input mask is cut from the card and the panel, so the rest of the
    // window is invisible and click-through.
    //
    // The window must not be resized to follow the content. A layer surface resizes
    // asynchronously, so a panel would be laid out against the old height and then again against
    // the new one, which shows as a snap.
    //
    // Much below 900 the Wi-Fi list starts to scroll at its default five networks.
    property int desiredPanelHeight: 900

    Loader {
        id: controlCenterLoader
        active: root.isOpen

        sourceComponent: PanelWindow {
            id: controlCenterPanel
            visible: root.isOpen

            exclusiveZone: 0
            implicitWidth: root.desiredPanelWidth
            implicitHeight: root.desiredPanelHeight

            WlrLayershell.namespace: "quickshell:controlCenter"
            color: "transparent"

            anchors {
                top: true
                right: true
            }

            HyprlandFocusGrab {
                id: grab
                windows: [controlCenterPanel]
                active: controlCenterLoader.active
                onCleared: () => {
                    if (!active) {
                        root.isOpen = false;
                    }
                }
            }

            ControlCenterContent {
                id: content
                anchors.fill: parent
                anchors.margins: 10

                availableHeight: parent.height - anchors.margins * 2
                transformOrigin: Item.TopRight
            }

            PopupMotion {
                target: content
            }

            // Plain geometry rather than `item`, which PopupMotion rules out.
            mask: Region {
                Region {
                    x: content.x + content.topWindow.x
                    y: content.y + content.topWindow.y
                    width: content.topWindow.width
                    height: content.topWindow.height
                }
                Region {
                    x: content.x + content.bottomWindow.x
                    y: content.y + content.bottomWindow.y
                    width: content.bottomWindow.width
                    height: content.bottomWindow.height
                }
            }
        }
    }
}
