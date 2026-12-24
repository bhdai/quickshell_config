import Quickshell
import QtQuick
import qs.modules.bar
import qs.services

/**
 * Builds the bar's battery indicator and its popup's contents against the live Battery singleton.
 * A missing required property is a load-time failure, so reaching the log line is most of the
 * assertion. A FloatingWindow stands in for the bar because a layer surface cannot be built
 * without a Wayland session.
 */
ShellRoot {
    FloatingWindow {
        implicitWidth: 400
        implicitHeight: 200
        visible: true

        BatteryIndicator {
            id: indicator
        }

        BatteryPopupContent {
            id: details
            width: 380
        }

        Timer {
            interval: 500
            running: true
            onTriggered: {
                console.log(`BATTERY_INDICATOR width=${Math.round(indicator.implicitWidth)} height=${Math.round(indicator.implicitHeight)} pluggedIn=${Battery.isPluggedIn} popupHeight=${Math.round(details.implicitHeight)}`);
                Qt.quit();
            }
        }
    }
}
