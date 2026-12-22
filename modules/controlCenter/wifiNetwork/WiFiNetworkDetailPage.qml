import qs.modules.common
import qs.modules.common.widgets
import qs.modules.controlCenter.detailPanel
import qs.services
import QtQuick
import QtQuick.Layouts

/**
 * The connected network's details, opened from the Wi-Fi panel, which closes the page when the
 * connection ends.
 *
 * `network` is null until a subpage is opened, and becomes null if the access point leaves the
 * scan. `Network.connectionDetails` is not polled, so the page refreshes it when shown.
 */
Item {
    id: root

    property WifiAccessPoint network

    readonly property var details: Network.connectionDetails
    readonly property string ssid: root.network?.ssid ?? ""

    signal back

    onVisibleChanged: {
        if (root.visible && root.ssid)
            Network.refreshConnectionDetails(root.ssid);
    }

    // A reconnect while the page is open replaces the details. A lost connection is not refreshed,
    // because that would blank the rows while the page slides out.
    Connections {
        target: Network

        function onActiveChanged() {
            if (root.visible && Network.active && root.ssid)
                Network.refreshConnectionDetails(root.ssid);
        }
    }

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
                text: "Network details"
                color: Appearance.colors.colOnLayer0
                font.pixelSize: Appearance.font.pixelSize.large
                font.bold: true
                elide: Text.ElideRight
            }

            // For what this page does not cover, such as static addressing, DNS overrides and 802.1X.
            RippleButton {
                implicitWidth: 40
                implicitHeight: 40
                padding: 0
                buttonRadius: Appearance.rounding.full
                colBackground: "transparent"
                colBackgroundHover: Appearance.colors.colLayer1Hover
                colRipple: Appearance.colors.colPrimary

                onClicked: Network.openConnectionEditor(root.ssid)

                contentItem: MaterialSymbol {
                    text: "edit"
                    iconSize: 22
                    color: Appearance.colors.colOnLayer0
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        Flickable {
            id: rowsView

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: rows.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            ColumnLayout {
                id: rows

                // Not `parent.width`: children are parented to the Flickable's contentItem, which has no
                // width of its own.
                width: rowsView.width
                spacing: 10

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
                        source: Network.networkSymbol(root.network?.strength ?? 0)
                        colorize: true
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: root.ssid
                    color: Appearance.colors.colOnLayer0
                    font.pixelSize: Appearance.font.pixelSize.larger
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    text: Network.connectionStatusLine(root.details)
                    visible: text.length > 0
                    color: Appearance.colors.colSubtext
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    Layout.bottomMargin: 4
                    spacing: 32

                    CircleAction {
                        symbol: "delete"
                        label: "Forget"
                        onTriggered: {
                            Network.forgetWifiNetwork(root.ssid);
                            root.back();
                        }
                    }

                    CircleAction {
                        symbol: "wifi_off"
                        label: "Disconnect"
                        onTriggered: {
                            Network.disconnectWifiNetwork();
                            root.back();
                        }
                    }
                }

                CardGroup {
                    Layout.fillWidth: true

                    SwitchRow {
                        Layout.fillWidth: true
                        label: "Connect automatically"
                        checked: root.details.autoconnect ?? false
                        onToggled: Network.setAutoconnect(root.ssid, !(root.details.autoconnect ?? false))
                    }

                    InfoRow {
                        Layout.fillWidth: true
                        label: "Signal strength"
                        value: Network.signalLabel(root.network?.strength ?? 0)
                    }

                    InfoRow {
                        Layout.fillWidth: true
                        label: "Frequency"
                        value: Network.frequencyLabel(root.network?.frequency ?? 0)
                        visible: value.length > 0
                    }

                    InfoRow {
                        Layout.fillWidth: true
                        label: "Security"
                        value: Network.securityLabel(root.network?.security ?? "")
                    }

                    // On a mesh or a repeater several radios share the SSID, and this tells them apart.
                    InfoRow {
                        Layout.fillWidth: true
                        label: "Access point"
                        value: root.network?.bssid ?? ""
                        visible: value.length > 0
                    }

                    InfoRow {
                        Layout.fillWidth: true
                        label: "Network usage"
                        value: Network.meteredLabel(root.details.metered ?? "")
                    }
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.topMargin: 4
                    text: "Network details"
                    color: Appearance.colors.colPrimary
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.bold: true
                }

                CardGroup {
                    Layout.fillWidth: true

                    InfoRow {
                        Layout.fillWidth: true
                        label: "IP address"
                        value: root.details.ipv4 ?? ""
                        visible: value.length > 0
                    }

                    InfoRow {
                        Layout.fillWidth: true
                        label: "Gateway"
                        value: root.details.gateway ?? ""
                        visible: value.length > 0
                    }

                    InfoRow {
                        Layout.fillWidth: true
                        label: "Subnet mask"
                        value: root.details.netmask ?? ""
                        visible: value.length > 0
                    }

                    InfoRow {
                        Layout.fillWidth: true
                        label: "DNS"
                        value: (root.details.dns ?? []).join(", ")
                        visible: value.length > 0
                    }

                    InfoRow {
                        Layout.fillWidth: true
                        label: "IPv6 address"
                        value: root.details.ipv6 ?? ""
                        visible: value.length > 0
                    }

                    InfoRow {
                        Layout.fillWidth: true
                        label: "MAC address"
                        value: root.details.mac ?? ""
                        visible: value.length > 0
                    }
                }
            }
        }
    }
}
