import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import qs.modules.bar
import qs.modules.common
import qs.modules.common.widgets
import qs.services

Item {
    id: root
    implicitWidth: trayIconsLayout.implicitWidth
    implicitHeight: 30

    // The bar's RowLayout still spends its spacing on a zero-width child, so an empty tray has
    // to be hidden.
    visible: TrayService.pinnedItems.length > 0 || TrayService.unpinnedItems.length > 0

    property bool trayOverflowOpen: false
    property bool menuActive: false

    function openMenu() {
        root.menuActive = true;
    }

    function closeMenu() {
        root.menuActive = false;
        if (root.trayOverflowOpen) {
            focusGrab.active = true;
        }
    }

    onVisibleChanged: {
        if (!root.visible)
            root.trayOverflowOpen = false;
    }

    onTrayOverflowOpenChanged: {
        if (root.trayOverflowOpen) {
            focusGrab.active = true;
        } else {
            focusGrab.active = false;
            root.menuActive = false;
        }
    }

    HyprlandFocusGrab {
        id: focusGrab
        active: false
        windows: overflowPopup.popupWindow ? [overflowPopup.popupWindow] : []
        onCleared: {
            // Opening a tray item's menu clears the grab; closeMenu() takes it again.
            if (root.menuActive) return;
            root.trayOverflowOpen = false;
        }
    }

    // The icons have no hover background: a translucent circle behind a full-colour icon looks
    // like a smudge. The tooltip is the hover response.
    RowLayout {
        id: trayIconsLayout
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Repeater {
            model: SystemTray.items

            delegate: SysTrayItem {
                visible: TrayService.isPinned(modelData.id)
                onMenuOpened: root.openMenu()
                onMenuClosed: root.closeMenu()
            }
        }

        // Shown even when nothing is hidden, because the popup is also where apps are unpinned.
        MouseArea {
            id: overflowButton
            implicitWidth: 30
            implicitHeight: 30
            hoverEnabled: true
            onClicked: root.trayOverflowOpen = !root.trayOverflowOpen

            Rectangle {
                anchors.fill: parent
                radius: root.trayOverflowOpen ? 10 : height / 2
                color: root.trayOverflowOpen ? Appearance.colors.colSecondaryContainer : overflowButton.containsMouse ? Appearance.colors.colLayer2Hover : "transparent"

                Behavior on radius {
                    NumberAnimation {
                        duration: 350
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animation.expressiveFastSpatial
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animation.expressiveEffects
                    }
                }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                text: "keyboard_arrow_down"
                iconSize: 22
                color: root.trayOverflowOpen ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer0
                rotation: root.trayOverflowOpen ? 180 : 0

                Behavior on rotation {
                    NumberAnimation {
                        duration: 350
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animation.expressiveFastSpatial
                    }
                }
            }

            Rectangle {
                visible: TrayService.unpinnedNeedsAttention && !root.trayOverflowOpen
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 4
                width: 8
                height: 8
                radius: 4
                color: Appearance.colors.colError
            }

            Tooltip {
                target: overflowButton
                active: !root.trayOverflowOpen
                side: Tooltip.Side.Below
                text: TrayService.unpinnedItems.length > 0 ? `${TrayService.unpinnedItems.length} hidden` : "Edit tray"
            }
        }
    }

    SysTrayOverflowPopup {
        id: overflowPopup
        isOpen: root.trayOverflowOpen
        anchorItem: overflowButton

        onCloseRequested: root.trayOverflowOpen = false
        onMenuOpened: root.openMenu()
        onMenuClosed: root.closeMenu()
    }
}
