import qs.modules.common
import qs.modules.common.widgets
import qs.modules.controlCenter.detailPanel
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

/**
 * One device's settings, opened from the Bluetooth panel.
 *
 * `device` is null until a subpage is opened, and becomes null if BlueZ drops the device.
 */
Item {
    id: root

    property BluetoothDevice device

    signal back

    // The panel's rows are still beside this page while it slides, and would take hover and clicks
    // through it. Declared first so that the page's own controls sit above it.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        cursorShape: Qt.ArrowCursor
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 15
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            RippleButton {
                implicitWidth: 40
                implicitHeight: 40
                padding: 0
                buttonRadius: Appearance.rounding.full
                colBackground: "transparent"
                colBackgroundHover: Appearance.colors.colLayer1Hover
                colRipple: Appearance.colors.colPrimary

                onClicked: root.back()

                contentItem: MaterialSymbol {
                    text: "arrow_back"
                    iconSize: 22
                    color: Appearance.colors.colOnLayer0
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Text {
                Layout.fillWidth: true
                text: "Device details"
                color: Appearance.colors.colOnLayer0
                font.pixelSize: Appearance.font.pixelSize.large
                font.bold: true
                elide: Text.ElideRight
            }
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 8
            implicitWidth: 88
            implicitHeight: 88
            radius: width / 2
            color: Appearance.colors.colSecondaryContainer

            CustomIcon {
                anchors.centerIn: parent
                width: 40
                height: 40
                source: BluetoothStatus.deviceSymbol(root.device?.icon ?? "")
                colorize: true
                color: Appearance.colors.colOnSecondaryContainer
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: root.device?.name || "Unknown device"
            color: Appearance.colors.colOnLayer0
            font.pixelSize: Appearance.font.pixelSize.larger
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            text: BluetoothStatus.deviceStatusLine(root.device)
            visible: text.length > 0
            color: Appearance.colors.colSubtext
            font.pixelSize: Appearance.font.pixelSize.smaller
            horizontalAlignment: Text.AlignHCenter
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 8
            spacing: 32

            CircleAction {
                symbol: "delete"
                label: "Forget"
                onTriggered: {
                    root.device?.forget();
                    root.back();
                }
            }

            CircleAction {
                symbol: root.device?.connected ? "bluetooth_disabled" : "bluetooth_connected"
                label: root.device?.connected ? "Disconnect" : "Connect"
                onTriggered: {
                    if (!root.device)
                        return;
                    if (root.device.connected)
                        root.device.disconnect();
                    else
                        root.device.connect();
                }
            }
        }

        CardGroup {
            Layout.fillWidth: true
            Layout.topMargin: 12

            SwitchRow {
                Layout.fillWidth: true
                label: "Connect automatically"
                checked: root.device?.trusted ?? false
                onToggled: {
                    if (root.device)
                        root.device.trusted = !root.device.trusted;
                }
            }

            InfoRow {
                Layout.fillWidth: true
                label: "Battery"
                value: BluetoothStatus.batteryLabel(root.device)
                visible: value.length > 0
            }

            InfoRow {
                Layout.fillWidth: true
                label: "Device type"
                value: BluetoothStatus.deviceTypeLabel(root.device?.icon ?? "")
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
