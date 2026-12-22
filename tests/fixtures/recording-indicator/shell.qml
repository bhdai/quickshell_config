import Quickshell
import QtQuick
import qs.services
import qs.modules.bar
import qs.modules.common.widgets

/**
 * Drives the indicator off the real ScreenRecording service and a real state file, so it covers
 * the FileView noticing the file appear and disappear. The glyph is measured because a missing
 * ligature does not fail to render: it draws the literal string "screen_record".
 */
ShellRoot {
    FloatingWindow {
        id: window

        implicitWidth: 300
        implicitHeight: 60
        visible: true

        property int step: 0

        RecordingIndicator {
            id: indicator
            anchors.centerIn: parent
        }

        MaterialSymbol {
            id: glyph
            text: "screen_record"
            iconSize: 15
            fill: 1
            visible: false
        }

        function report(name) {
            console.log(`RECORDING name=${name} width=${Math.round(indicator.implicitWidth)} visible=${indicator.visible} clock=${ScreenRecording.elapsedText} hasClock=${ScreenRecording.hasClock} glyph=${Math.round(glyph.implicitWidth)}`);
        }

        Timer {
            interval: 700
            running: true
            repeat: true

            onTriggered: {
                window.step++;
                if (window.step === 1) {
                    window.report("recording");
                    Quickshell.execDetached(["rm", "-f", ScreenRecording.statePath]);
                } else {
                    window.report("stopped");
                    Qt.quit();
                }
            }
        }
    }
}
