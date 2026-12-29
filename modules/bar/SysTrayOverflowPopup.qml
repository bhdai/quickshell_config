import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.common.widgets

Scope {
    id: root

    property bool isOpen: false
    /// The button that opens the popup, which is centred under it.
    required property Item anchorItem

    readonly property var popupWindow: popupLoader.item

    signal closeRequested()
    signal menuOpened()
    signal menuClosed()

    Loader {
        id: popupLoader
        active: root.isOpen

        sourceComponent: PanelWindow {
            id: popupPanel

            readonly property var barWindow: root.anchorItem.QsWindow.window
            // Leaves room for PopupMotion's overshoot.
            readonly property int inset: 8
            // Read once: mapToItem registers no dependency, and the button does not move while the
            // popup is open because pinned apps are added on its left.
            property real anchorCenter: 0

            screen: barWindow.screen
            visible: true
            color: "transparent"
            exclusiveZone: 0
            implicitWidth: content.implicitWidth + inset * 2
            implicitHeight: content.implicitHeight + inset * 2

            WlrLayershell.namespace: "quickshell:systray-overflow"
            WlrLayershell.layer: WlrLayer.Overlay

            anchors {
                top: true
                right: true
            }
            margins.right: Math.max(0, barWindow.width - anchorCenter - implicitWidth / 2)

            Component.onCompleted: anchorCenter = root.anchorItem.mapToItem(null, root.anchorItem.width / 2, 0).x

            SysTrayOverflowContent {
                id: content
                anchors.centerIn: parent
                transformOrigin: Item.Top
                focus: true
                Keys.onEscapePressed: root.closeRequested()

                onCloseRequested: root.closeRequested()
                onMenuOpened: root.menuOpened()
                onMenuClosed: root.menuClosed()
            }

            PopupMotion {
                target: content
            }
        }
    }
}
