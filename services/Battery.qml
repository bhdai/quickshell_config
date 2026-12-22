pragma Singleton

import Quickshell
import Quickshell.Services.UPower
import QtQuick
import Quickshell.Io

Singleton {
    property bool available: UPower.displayDevice.isLaptopBattery
    property var chargeState: UPower.displayDevice.state
    property bool isCharging: chargeState == UPowerDeviceState.Charging

    // Read from the line-power supplies because the battery's own state is inconsistent while
    // plugged in but not charging: it can be PendingCharge at a charge threshold, FullyCharged, or
    // Discharging at 0W on some hardware.
    property bool isPluggedIn: !UPower.onBattery
    property real percentage: UPower.displayDevice?.percentage ?? 1
    readonly property bool allowAutomaticSuspend: true

    property bool isLow: available && (percentage <= 0.5)
    property bool isCritical: available && (percentage <= 0.2)
    property bool isSuspending: available && (percentage <= 0.1)

    // Gated on being unplugged rather than on not charging, because a battery held at its charge
    // threshold is idle while plugged in and must not trigger a warning or a suspend.
    property bool isLowAndUnplugged: isLow && !isPluggedIn
    property bool isCriticalAndUnplugged: isCritical && !isPluggedIn
    property bool isSuspendingAndUnplugged: allowAutomaticSuspend && isSuspending && !isPluggedIn

    property real energyRate: UPower.displayDevice.changeRate
    property real timeToEmpty: UPower.displayDevice.timeToEmpty
    property real timeToFull: UPower.displayDevice.timeToFull

    // In percent, or 0 when no battery reports a usable value.
    property real health: {
        for (let i = 0; i < UPower.devices.values.length; i++) {
            let device = UPower.devices.values[i];
            if (device.isLaptopBattery && device.healthSupported) {
                let hp = device.healthPercentage;
                // A value below 1 is taken to be a fraction rather than a percentage.
                if (hp <= 0) return 0;
                return hp < 1 ? hp * 100 : hp;
            }
        }
        return 0;
    }

    onIsLowAndUnpluggedChanged: {
        if (available && isLowAndUnplugged)
            Quickshell.execDetached(["notify-send", "Low battery", "Consider plugging in your device", "-u", "critical", "-a", "Shell"]);
    }

    onIsCriticalAndUnpluggedChanged: {
        if (available && isCriticalAndUnplugged)
            Quickshell.execDetached(["notify-send", "Critical low battery", "Plug in your device immediately.\nAutomatic suspend at 10%", "-u", "critical", "-a", "Shell"]);
    }

    onIsSuspendingAndUnpluggedChanged: {
        if (available && isSuspendingAndUnplugged) {
            Quickshell.execDetached(["bash", "-c", `systemctl suspend || loginctl suspend`]);
        }
    }
}
