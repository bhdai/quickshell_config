pragma Singleton
import Quickshell
import Quickshell.Io

Singleton {
    id: service

    property bool isActive: false

    // Updates `isActive` before warp-cli finishes so the UI responds at once. The exit handlers
    // below undo it if the command fails.
    function toggle(): void {
        service.isActive = !service.isActive;

        if (service.isActive) {
            connectProc.running = true;
        } else {
            disconnectProc.running = true;
        }
    }

    Process {
        id: connectProc
        command: ["warp-cli", "connect"]
        running: false
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                service.isActive = false;
                Quickshell.execDetached(["notify-send", "WARP Connection Failed", "warp-cli connect exited with error", "-u", "critical", "-a", "Shell"]);
            }
        }
    }

    Process {
        id: disconnectProc
        command: ["warp-cli", "disconnect"]
        running: false
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                service.isActive = true;
                Quickshell.execDetached(["notify-send", "WARP Disconnection Failed", "warp-cli disconnect exited with error", "-u", "critical", "-a", "Shell"]);
            }
        }
    }

    Process {
        id: fetchActiveState
        command: ["warp-cli", "status"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.includes("Connected")) {
                    service.isActive = true;
                } else if (text.includes("Disconnected")) {
                    service.isActive = false;
                }
            }
        }
    }

    IpcHandler {
        target: "warp"

        function toggle(): void {
            service.toggle();
        }

        function getState(): bool {
            return service.isActive;
        }
    }
}
