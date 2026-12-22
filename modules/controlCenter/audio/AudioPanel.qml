import qs.modules.common
import qs.modules.common.widgets
import qs.modules.controlCenter.detailPanel
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

/**
 * The control center destroys this panel when it closes, so the node tracking and availability
 * polling below run only while it is on screen.
 */
Item {
    id: root

    signal closePanel

    property real maxPanelHeight: 600

    // Not sized to the lists: apps start and stop streams while the panel is open.
    implicitHeight: root.maxPanelHeight

    // See nodeRows in services/audio_nodes.js for why the lists hold primitives. The snapshot is taken a
    // moment after the graph changes, so that a node PipeWire is removing is gone before a
    // delegate looks it up.
    property var outputRows: []
    property var streamRows: []

    Component.onCompleted: snapshotTimer.triggered()

    Connections {
        target: Audio
        function onOutputsChanged() {
            snapshotTimer.restart();
        }
        function onAppStreamsChanged() {
            snapshotTimer.restart();
        }
    }

    Timer {
        id: snapshotTimer
        interval: 50
        onTriggered: {
            root.outputRows = Audio.nodeRows(Audio.outputs);
            root.streamRows = Audio.nodeRows(Audio.appStreams);
        }
    }

    // Plugging in HDMI or a jack changes a port, not the node list, so it has to be polled.
    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: Audio.refreshOutputAvailability()
    }

    PwObjectTracker {
        objects: Audio.outputs.concat(Audio.appStreams)
    }

    component SectionLabel: Text {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        color: Appearance.colors.colPrimary
        font.pixelSize: Appearance.font.pixelSize.smaller
        font.bold: true
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.colors.colLayer0
        radius: 20
        border.width: 1
        border.color: Appearance.colors.colOutlineVariant
    }

    DetailPanel {
        anchors.fill: parent
        title: "Sound"
        subtitle: "Choose where sound plays and how loud each app is"
        switchLabel: "Mute output"
        switchChecked: Audio.sink?.audio?.muted ?? false

        onSwitchToggled: {
            if (Audio.sink?.audio)
                Audio.sink.audio.muted = !Audio.sink.audio.muted;
        }
        onDone: root.closePanel()

        Flickable {
            id: flick
            anchors.fill: parent
            clip: true
            contentHeight: column.implicitHeight
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: column
                width: flick.width
                spacing: 8

                SectionLabel {
                    text: "Output"
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    Repeater {
                        model: ScriptModel {
                            values: root.outputRows
                            objectProp: "key"
                        }

                        delegate: AudioOutputItem {
                            required property var modelData
                            required property int index

                            Layout.fillWidth: true
                            node: Audio.nodeFor(modelData.id, modelData.name)
                            first: index === 0
                            last: index === root.outputRows.length - 1
                        }
                    }
                }

                SectionLabel {
                    Layout.topMargin: 8
                    text: "Apps"
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    Repeater {
                        model: ScriptModel {
                            values: root.streamRows
                            objectProp: "key"
                        }

                        delegate: AudioStreamItem {
                            required property var modelData
                            required property int index

                            Layout.fillWidth: true
                            node: Audio.nodeFor(modelData.id, modelData.name)
                            first: index === 0
                            last: index === root.streamRows.length - 1
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        visible: root.streamRows.length === 0
                        implicitHeight: 56
                        radius: Appearance.rounding.normal
                        color: Appearance.colors.colLayer1

                        Text {
                            anchors.centerIn: parent
                            text: "No apps are playing sound"
                            color: Appearance.colors.colSubtext
                            font.pixelSize: Appearance.font.pixelSize.smaller
                        }
                    }
                }
            }
        }
    }
}
