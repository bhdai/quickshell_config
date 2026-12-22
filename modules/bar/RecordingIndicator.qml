import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root

    readonly property color accent: Appearance.colors.colOnErrorContainer

    // expressiveFastSpatial overshoots, so on the way out this goes below zero and the width has
    // to be clamped.
    property real progress: ScreenRecording.active ? 1 : 0

    implicitWidth: pill.implicitWidth * Math.max(0, progress)
    implicitHeight: pill.implicitHeight
    // An invisible item also gives up its share of the row's spacing.
    visible: progress > 0.001
    opacity: Math.min(1, progress * 1.6)
    clip: true

    Behavior on progress {
        NumberAnimation {
            duration: 200
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animation.expressiveFastSpatial
        }
    }

    WrapperRectangle {
        id: pill

        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: 22
        radius: Appearance.rounding.full
        color: Appearance.colors.colErrorContainer

        leftMargin: 8
        rightMargin: 9

        RowLayout {
            spacing: 5

            MaterialSymbol {
                text: "screen_record"
                fill: 1
                iconSize: 15
                color: root.accent
                Layout.alignment: Qt.AlignVCenter

                SequentialAnimation on opacity {
                    running: ScreenRecording.active
                    loops: Animation.Infinite
                    alwaysRunToEnd: true

                    NumberAnimation {
                        to: 0.45
                        duration: 700
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: 1
                        duration: 700
                        easing.type: Easing.InOutSine
                    }
                }
            }

            Text {
                // Monospaced so the row to the left does not shift as the digits change.
                text: ScreenRecording.elapsedText
                visible: ScreenRecording.hasClock
                color: root.accent
                font.family: Appearance.font.family.monospace
                font.pixelSize: 12
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }
}
