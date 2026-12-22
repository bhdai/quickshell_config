import Quickshell
import QtQuick
import qs.modules.common
import qs.modules.lock

/**
 * Builds the power controls and arms one. The smoke run never raises a lock, so a QML error
 * here would otherwise first appear on a locked screen. Nothing is confirmed, because that
 * would call the session service and reboot the machine. The controls sit in a window because
 * QtQuick.Layouts only recomputes an implicit size on a polish pass, and an item no window owns
 * is never polished.
 */
ShellRoot {
    FloatingWindow {
        implicitWidth: 800
        implicitHeight: 200
        visible: true

        LockPowerControls {
            id: controls
        }

        Timer {
            interval: 500
            running: true
            onTriggered: {
                controls.press("poweroff");
                const armed = controls.pending;

                // A press on a sibling has to move the confirm rather than fire what was armed.
                controls.press("reboot");

                console.log(`LOCK_POWER_CONTROLS width=${Math.round(controls.implicitWidth)} minWidth=${Math.round(3 * Appearance.sizes.lockPowerButton)} armed=${armed} moved=${controls.pending}`);
                Qt.quit();
            }
        }
    }
}
