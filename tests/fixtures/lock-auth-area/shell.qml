import Quickshell
import QtQuick
import qs.modules.lock

/**
 * Walks the password prompt through all six interaction states. The smoke run never raises a
 * lock, so a QML error in a failure treatment would otherwise first appear on a locked screen.
 * The prompt reads no singleton, so every state is set as plain properties with no PAM
 * involved.
 */
ShellRoot {
    FloatingWindow {
        implicitWidth: 600
        implicitHeight: 300
        visible: true

        LockAuthArea {
            id: area

            width: 450
            inputAvailable: true
        }

        Timer {
            interval: 500
            running: true
            onTriggered: {
                const walk = [
                    {
                        label: "idle"
                    },
                    {
                        label: "typing",
                        text: "hunter2"
                    },
                    {
                        label: "authenticating",
                        authenticating: true,
                        maskedLength: 7
                    },
                    {
                        label: "rejected",
                        messageRole: "error",
                        message: "Password incorrect. Try again."
                    },
                    {
                        label: "maxTries",
                        messageRole: "warning",
                        message: "Too many failed attempts. Wait a moment, then try again."
                    },
                    {
                        label: "unavailable",
                        messageRole: "unavailable",
                        message: "Password authentication is unavailable."
                    }
                ];

                for (const step of walk) {
                    area.text = step.text ?? "";
                    area.authenticating = step.authenticating ?? false;
                    area.maskedLength = step.maskedLength ?? 0;
                    area.messageRole = step.messageRole ?? "none";
                    area.message = step.message ?? "";

                    const treatment = area.treatment;
                    console.log(`LOCK_AUTH_AREA step=${step.label} state=${area.authState} tone=${treatment.tone} filled=${treatment.filled} shake=${treatment.shake} spin=${treatment.spin} icons=${treatment.fieldIcon}/${treatment.statusIcon}/${treatment.submitIcon} height=${Math.round(area.implicitHeight)}`);
                }

                Qt.quit();
            }
        }
    }
}
