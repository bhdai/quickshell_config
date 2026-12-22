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

        Loader {
            id: overflowButtonLoader
            active: TrayService.unpinnedItems.length > 0
            visible: active
            Layout.preferredWidth: active ? 30 : 0
            Layout.preferredHeight: active ? 30 : 0

            sourceComponent: MouseArea {
                id: overflowButton
                implicitWidth: 30
                implicitHeight: 30
                hoverEnabled: true

                onClicked: {
                    root.trayOverflowOpen = !root.trayOverflowOpen;
                }

                CustomIcon {
                    anchors.centerIn: parent
                    source: "go-down-symbolic"
                    width: 16
                    height: 16
                    colorize: true
                    color: root.trayOverflowOpen ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer0

                    rotation: root.trayOverflowOpen ? 180 : 0

                    Behavior on rotation {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutQuad
                        }
                    }
                }
            }
        }
    }

    SysTrayOverflowPopup {
        id: overflowPopup
        isOpen: root.trayOverflowOpen
        anchorItem: root

        onMenuOpened: root.openMenu()
        onMenuClosed: root.closeMenu()
    }
}
