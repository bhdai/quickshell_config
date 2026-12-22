import Quickshell
import QtQuick
import qs.modules.lock

/**
 * Walks the fingerprint affordance through every state. Two of them need a reader, so a QML
 * error there would otherwise first appear on a locked screen. The affordance reads no
 * singleton, so the state is set as a plain property with no PAM involved.
 */
ShellRoot {
    FloatingWindow {
        implicitWidth: 600
        implicitHeight: 200
        visible: true

        LockFingerprint {
            id: affordance

            anchors.centerIn: parent
            phase: "armed"
        }

        Timer {
            interval: 500
            running: true
            onTriggered: {
                for (const phase of ["absent", "armed", "rejected", "a-fourth-state"]) {
                    affordance.phase = phase;

                    const treatment = affordance.treatment;
                    console.log(`LOCK_FINGERPRINT phase=${phase} visible=${treatment.visible} tone=${treatment.tone} shake=${treatment.shake}`);
                }

                // A positioner's implicit size settles in the layout pass, so reading it inside
                // the walk would report the previous state.
                affordance.phase = "armed";
                settle.start();
            }
        }

        Timer {
            id: settle

            interval: 200
            onTriggered: {
                console.log(`LOCK_FINGERPRINT_LAYOUT width=${Math.round(affordance.implicitWidth)} height=${Math.round(affordance.implicitHeight)}`);
                Qt.quit();
            }
        }
    }
}
