pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import "charge_limit.js" as Logic

/**
 * The battery charge limit that TLP applies, and lifting it until the next reboot.
 *
 * Changing it runs tlp through pkexec, so the user gets a password prompt that takes keyboard
 * focus. `pending` is true for as long as that lasts.
 */
Singleton {
    id: root

    readonly property var device: UPower.devices.values.find(device => device.isLaptopBattery) ?? null
    readonly property string battery: device?.nativePath ?? ""

    // The configured limit, which stays the same while it is lifted. 0..1, or 0 for none.
    property real limit: 0
    property int stopThreshold: 0

    readonly property bool available: limit > 0 && stopThreshold > 0
    readonly property bool lifted: stopThreshold >= 100
    readonly property real target: available && !lifted ? limit : 1
    readonly property bool pending: setter.running
    property bool failed: false

    function setLifted(lift: bool): void {
        if (root.pending || lift === root.lifted)
            return;
        root.failed = false;
        // Not `tlp fullcharge`, which sets the same thresholds but refuses to run on battery.
        // Without thresholds, setcharge restores the configured ones.
        setter.command = ["pkexec", "tlp", "setcharge", ...(lift ? ["96", "100"] : []), root.battery];
        setter.running = true;
    }

    // sysfs does not report changes, so whoever shows the limit has to ask for a fresh reading.
    function refresh(): void {
        if (root.battery === "")
            return;
        thresholdFile.reload();
        configReader.running = true;
    }

    function formatTimeTo(goal: real): string {
        const seconds = Logic.secondsToTarget(Battery.percentage, goal, root.device?.energyCapacity ?? 0, Battery.energyRate);
        return seconds > 0 ? Logic.formatDuration(seconds) : "";
    }

    function formatDuration(seconds: real): string {
        return Logic.formatDuration(seconds);
    }

    onBatteryChanged: refresh()

    FileView {
        id: thresholdFile
        path: root.battery === "" ? "" : `/sys/class/power_supply/${root.battery}/charge_control_end_threshold`
        printErrors: false
        onLoaded: root.stopThreshold = parseInt(thresholdFile.text()) || 0
        onLoadFailed: root.stopThreshold = 0
    }

    Process {
        id: configReader
        // TLP reads tlp.conf last.
        command: ["sh", "-c", "cat /etc/tlp.d/*.conf /etc/tlp.conf 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.limit = Logic.parseStopThreshold(text, root.battery) / 100
        }
    }

    Process {
        id: setter
        onExited: exitCode => {
            // pkexec exits with 126 when the user dismisses the prompt.
            root.failed = exitCode !== 0 && exitCode !== 126;
            thresholdFile.reload();
        }
    }
}
