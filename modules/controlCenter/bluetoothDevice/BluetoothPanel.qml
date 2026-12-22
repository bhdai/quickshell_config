import qs.modules.common
import qs.modules.common.widgets
import qs.modules.controlCenter.detailPanel
import qs.services
import QtQuick
import Quickshell
import Quickshell.Bluetooth

Item {
    id: root

    signal closePanel

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    // Kept while the subpage slides back out, so that its content does not blank mid-animation.
    // Becomes null, which closes the subpage, when BlueZ drops the device.
    property BluetoothDevice detailDevice: null
    property bool detailOpen: false
    property real maxPanelHeight: 600

    // Not sized to the list: discovery is live, so the panel would change height whenever a device
    // appeared or went away.
    implicitHeight: root.maxPanelHeight
    clip: true

    // Discovery keeps the radio busy until it is stopped, and closing the control center destroys
    // this panel without emitting `closePanel`.
    Component.onDestruction: {
        if (root.adapter)
            root.adapter.discovering = false;
    }

    onDetailDeviceChanged: {
        if (!detailDevice)
            detailOpen = false;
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
        title: "Bluetooth"
        subtitle: "Tap to connect or disconnect a device"
        scanning: root.adapter?.discovering ?? false
        switchLabel: "Use Bluetooth"
        switchChecked: root.adapter?.enabled ?? false

        onSwitchToggled: {
            const adapter = root.adapter;
            if (!adapter)
                return;
            // The switch only moves once BlueZ confirms, which invites a second press while the adapter
            // is still changing state. BlueZ answers that press with org.bluez.Error.Busy.
            if (adapter.state === BluetoothAdapterState.Enabling || adapter.state === BluetoothAdapterState.Disabling)
                return;
            adapter.enabled = !adapter.enabled;
        }
        onDone: root.closePanel()

        footerLeading: RippleButton {
            implicitHeight: 40
            implicitWidth: 140
            padding: 0
            buttonRadius: Appearance.rounding.full
            colBackground: Appearance.colors.colSecondaryContainer
            colBackgroundHover: Appearance.colors.colSecondaryContainerHover
            colRipple: Appearance.colors.colPrimary

            onClicked: {
                if (!root.adapter)
                    return;
                root.adapter.pairable = true;
                root.adapter.discovering = true;
            }

            contentItem: Text {
                text: "Pair new device"
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Appearance.font.pixelSize.smaller
                font.bold: true
                color: Appearance.colors.colOnSecondaryContainer
            }
        }

        ListView {
            id: deviceList
            anchors.fill: parent
            clip: true
            spacing: 0

            model: ScriptModel {
                values: BluetoothStatus.sortDevices(Bluetooth.devices.values)
            }

            delegate: BluetoothDeviceItem {
                required property BluetoothDevice modelData

                device: modelData
                // Not anchors to `parent`: a vertical ListView's contentItem has no width of its own,
                // so an anchored row collapses to nothing.
                width: deviceList.width

                onOpenDetails: {
                    root.detailDevice = device;
                    root.detailOpen = true;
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

    BluetoothDeviceDetailPage {
        id: detailPage

        width: root.width
        height: root.height
        x: root.detailOpen ? 0 : root.width
        visible: x < root.width
        device: root.detailDevice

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
