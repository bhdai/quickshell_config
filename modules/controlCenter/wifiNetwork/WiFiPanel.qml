import qs.modules.common
import qs.modules.common.widgets
import qs.modules.controlCenter.detailPanel
import qs.services
import QtQuick
import Quickshell

Item {
    id: root

    signal closePanel

    readonly property int collapsedCount: 5
    readonly property var sortedNetworks: Network.sortWifiNetworks(Network.wifiNetworks)
    property bool showAll: false
    // Kept while the subpage slides back out, so that its content does not blank mid-animation.
    // Becomes null, which closes the subpage, when the access point leaves the scan.
    property WifiAccessPoint detailNetwork: null
    property bool detailOpen: false
    property real maxPanelHeight: 720

    // Not sized to the list: scanning is live, so the panel would change height whenever an access
    // point appeared or went away.
    implicitHeight: root.maxPanelHeight
    clip: true

    onDetailNetworkChanged: {
        if (!detailNetwork)
            detailOpen = false;
    }

    // The subpage describes a live connection, which can also end by going out of range.
    Connections {
        target: root.detailNetwork

        function onActiveChanged() {
            if (!root.detailNetwork.active)
                root.detailOpen = false;
        }
    }

    // One background for both pages. The colour is translucent, so if each page had its own, the
    // list would show through the subpage.
    Rectangle {
        anchors.fill: parent
        color: Appearance.colors.colLayer0
        radius: 20
        border.width: 1
        border.color: Appearance.colors.colOutlineVariant
    }

    DetailPanel {
        id: panel

        // The two pages move together and never overlap, because neither has a background of its
        // own to hide the other.
        width: root.width
        height: root.height
        x: root.detailOpen ? -root.width : 0
        visible: x > -root.width
        title: "Wi-Fi"
        subtitle: "Tap a network to connect"
        scanning: Network.wifiScanning
        switchLabel: "Use Wi-Fi"
        switchChecked: Network.wifiEnabled

        onSwitchToggled: Network.toggleWifi()
        onDone: root.closePanel()

        footerLeading: RippleButton {
            implicitHeight: 40
            implicitWidth: 120
            padding: 0
            buttonRadius: Appearance.rounding.full
            colBackground: Appearance.colors.colSecondaryContainer
            colBackgroundHover: Appearance.colors.colSecondaryContainerHover
            colRipple: Appearance.colors.colPrimary

            onClicked: Network.openConnectionEditor()

            contentItem: Text {
                text: "Advanced"
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Appearance.font.pixelSize.smaller
                font.bold: true
                color: Appearance.colors.colOnSecondaryContainer
            }
        }

        ListView {
            id: networkList

            anchors.fill: parent
            clip: true
            spacing: 0

            model: ScriptModel {
                values: Network.visibleWifiNetworks(root.sortedNetworks, root.collapsedCount, root.showAll)
            }

            delegate: WiFiNetworkItem {
                required property WifiAccessPoint modelData

                network: modelData
                // Not anchors to `parent`: a vertical ListView's contentItem has no width of its own,
                // so an anchored row collapses to nothing.
                width: networkList.width

                onOpenDetails: {
                    root.detailNetwork = network;
                    root.detailOpen = true;
                }
            }

            footer: RippleButton {
                width: networkList.width
                implicitHeight: visible ? 48 : 0
                visible: root.sortedNetworks.length > root.collapsedCount
                padding: 0
                buttonRadius: Appearance.rounding.normal
                colBackground: "transparent"
                colBackgroundHover: Appearance.colors.colLayer1Hover
                colRipple: Appearance.colors.colPrimary

                onClicked: root.showAll = !root.showAll

                contentItem: Item {
                    Text {
                        anchors {
                            left: parent.left
                            leftMargin: 12
                            verticalCenter: parent.verticalCenter
                        }
                        text: root.showAll ? "See less" : "See all"
                        color: Appearance.colors.colOnLayer0
                        font.pixelSize: Appearance.font.pixelSize.small
                    }

                    CustomIcon {
                        anchors {
                            right: parent.right
                            rightMargin: 12
                            verticalCenter: parent.verticalCenter
                        }
                        width: 20
                        height: 20
                        source: "go-down-symbolic"
                        colorize: true
                        color: Appearance.colors.colOnLayer0
                        rotation: root.showAll ? 180 : 0

                        Behavior on rotation {
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animation.expressiveEffects
                            }
                        }
                    }
                }
            }
        }

        Behavior on x {
            NumberAnimation {
                duration: 300
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.expressiveEffects
            }
        }
    }

    WiFiNetworkDetailPage {
        id: detailPage

        width: root.width
        height: root.height
        x: root.detailOpen ? 0 : root.width
        visible: x < root.width
        network: root.detailNetwork

        onBack: root.detailOpen = false

        Behavior on x {
            NumberAnimation {
                duration: 300
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animation.expressiveEffects
            }
        }
    }
}
