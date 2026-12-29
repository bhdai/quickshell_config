import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.widgets
import qs.services

/// A tray app's icon and input. While `editing`, a click pins or hides the app instead of opening it.
MouseArea {
    id: root

    required property SystemTrayItem modelData
    property bool editing: false
    property int iconSize: 21

    readonly property string label: modelData.tooltipTitle || modelData.title || modelData.id

    signal activated()
    signal menuOpened()
    signal menuClosed()

    implicitWidth: 30
    implicitHeight: 30
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    function openMenu(): void {
        if (!root.modelData.hasMenu)
            return;
        menuLoader.active = true;
        menuLoader.item.open();
    }

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton || (root.modelData.onlyMenu && !root.editing)) {
            root.openMenu();
        } else if (root.editing) {
            TrayService.togglePin(root.modelData.id);
        } else {
            root.modelData.activate();
            root.activated();
        }
    }

    IconImage {
        anchors.centerIn: parent
        implicitSize: root.iconSize
        source: root.modelData.icon

        Rectangle {
            visible: root.modelData.status === Status.NeedsAttention
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: -3
            width: 8
            height: 8
            radius: 4
            color: Appearance.colors.colError
        }
    }

    Tooltip {
        target: root
        side: Tooltip.Side.Below
        // Always the plain variant: a rich card only for the items that have a description would
        // give one strip of icons two different tooltips.
        text: {
            if (root.editing)
                return `${TrayService.isPinned(root.modelData.id) ? "Hide" : "Pin"} ${root.label}`;
            const description = root.modelData.tooltipDescription;
            return description ? `${root.label}\n${description}` : root.label;
        }
    }

    Loader {
        id: menuLoader
        active: false

        sourceComponent: QsMenuAnchor {
            menu: root.modelData.menu

            anchor {
                window: root.QsWindow.window
                item: root
                edges: Edges.Bottom | Edges.Left
                gravity: Edges.Bottom | Edges.Left
            }

            Component.onCompleted: {
                root.menuOpened();
            }

            onClosed: {
                root.menuClosed();
                menuLoader.active = false;
            }
        }
    }
}
