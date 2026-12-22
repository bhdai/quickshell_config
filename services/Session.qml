pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    property bool sessionOpen: false

    function toggleSession() {
        sessionOpen = !sessionOpen;
    }

    function closeSession() {
        sessionOpen = false;
    }

    function lock() {
        sessionOpen = false;
        Quickshell.execDetached(["loginctl", "lock-session"]);
    }

    function suspend() {
        sessionOpen = false;
        Quickshell.execDetached(["bash", "-c", "systemctl suspend || loginctl suspend"]);
    }

    function logout() {
        sessionOpen = false;
        Quickshell.execDetached(["pkill", "-i", "Hyprland"]);
    }

    function poweroff() {
        sessionOpen = false;
        Quickshell.execDetached(["bash", "-c", "systemctl poweroff || loginctl poweroff"]);
    }

    function reboot() {
        sessionOpen = false;
        Quickshell.execDetached(["bash", "-c", "reboot || loginctl reboot"]);
    }

    // The firmware reads this one-shot EFI variable at power-on, so it works with any boot loader.
    // There is no loginctl fallback because loginctl has no --firmware-setup.
    function rebootToFirmware() {
        sessionOpen = false;
        Quickshell.execDetached(["systemctl", "reboot", "--firmware-setup"]);
    }
}
