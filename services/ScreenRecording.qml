pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "screen_recording.js" as ScreenRecording

// Watches the state file that the Hyprland config's capture-screenrecording script keeps for the
// lifetime of a recording. Its content is the path being recorded to.
Singleton {
    id: root

    readonly property string statePath: `${Quickshell.env("XDG_RUNTIME_DIR")}/screenrecording-filename`

    property string path: ""
    readonly property bool active: root.path !== ""

    // Epoch milliseconds, or 0 when the path carries no timestamp.
    readonly property real startedAt: {
        const parsed = ScreenRecording.parseStartTime(root.path);
        return parsed === null ? 0 : parsed;
    }
    readonly property bool hasClock: root.startedAt > 0

    property real now: 0
    readonly property int elapsed: root.hasClock ? Math.max(0, Math.floor((root.now - root.startedAt) / 1000)) : 0
    readonly property string elapsedText: ScreenRecording.formatElapsed(root.elapsed)

    FileView {
        path: root.statePath
        watchChanges: true
        // The file is absent whenever nothing is being recorded.
        printErrors: false

        onLoaded: {
            root.path = text().trim();
            // Without this, a recording already in progress would read 0:00 until the first tick.
            root.now = Date.now();
        }
        onLoadFailed: root.path = ""
        onFileChanged: reload()
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.active
        onTriggered: root.now = Date.now()
    }
}
