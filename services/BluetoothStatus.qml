pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import QtQuick
import "BluetoothFormat.js" as BluetoothFormat

Singleton {
    id: root

    readonly property bool enabled: Bluetooth.defaultAdapter?.enabled ?? false
    readonly property BluetoothDevice firstActiveDevice: Bluetooth.defaultAdapter?.devices.values.find(device => device.connected) ?? null
    readonly property int activeDeviceCount: Bluetooth.defaultAdapter?.devices.values.filter(device => device.connected).length ?? 0
    readonly property bool connected: Bluetooth.devices.values.some(d => d.connected)

    readonly property bool isTransitioning: {
        const adapter = Bluetooth.defaultAdapter;
        if (!adapter)
            return false;

        if (adapter.state === BluetoothAdapterState.Enabling || adapter.state === BluetoothAdapterState.Disabling) {
            return true;
        }

        return adapter.devices.values.some(device => device.state === BluetoothDeviceState.Connecting || device.state === BluetoothDeviceState.Disconnecting);
    }

    readonly property string symbol: {
        const adapter = Bluetooth.defaultAdapter;

        if (!adapter) {
            return "bluetooth-disabled-symbolic";
        }

        if (adapter.state === BluetoothAdapterState.Disabled || adapter.state === BluetoothAdapterState.Blocked) {
            return "bluetooth-disabled-symbolic";
        }

        if (adapter.state === BluetoothAdapterState.Enabling || adapter.state === BluetoothAdapterState.Disabling) {
            return "bluetooth-acquiring-symbolic";
        }

        const devices = adapter.devices.values;

        const hasTransitioningDevice = devices.some(device => device.state === BluetoothDeviceState.Connecting || device.state === BluetoothDeviceState.Disconnecting);

        if (hasTransitioningDevice) {
            return "bluetooth-acquiring-symbolic";
        }

        const hasConnectedDevice = devices.some(device => device.state === BluetoothDeviceState.Connected);

        if (hasConnectedDevice) {
            return "bluetooth-active-symbolic";
        }

        return "bluetooth-disconnected-symbolic";
    }

    // Re-exported so that panels reach the BluetoothFormat.js helpers through qs.services instead
    // of a relative import, which this repo's conventions rule out.
    function deviceStatusLine(device: BluetoothDevice): string {
        if (!device)
            return "";
        return BluetoothFormat.deviceStatusLine({
            paired: device.paired,
            connected: device.connected,
            pairing: device.pairing,
            batteryAvailable: device.batteryAvailable,
            battery: device.battery
        });
    }

    function deviceSymbol(iconName: string): string {
        return BluetoothFormat.deviceSymbol(iconName);
    }

    function deviceTypeLabel(iconName: string): string {
        return BluetoothFormat.deviceTypeLabel(iconName);
    }

    function batteryLabel(device: BluetoothDevice): string {
        if (!device)
            return "";
        return BluetoothFormat.batteryLabel({
            batteryAvailable: device.batteryAvailable,
            battery: device.battery
        });
    }

    // `devices` is deliberately untyped: annotating it `list<BluetoothDevice>` makes QML
    // coerce the adapter's QList<QObject*> to a typed list, which fails element-wise and
    // silently hands the sort an empty list.
    function sortDevices(devices): var {
        return BluetoothFormat.sortDevices(devices);
    }
}
