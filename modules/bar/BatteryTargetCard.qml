import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * One charge target drawn as a battery whose top is that target, so it reads as full on reaching
 * it. The surface moves while the battery is charging towards it.
 */
MouseArea {
    id: root

    required property real goal
    required property bool selected
    required property string label
    required property string symbol

    readonly property color foreground: selected ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSurfaceVariant
    readonly property int cornerRadius: 28

    readonly property string timeText: {
        if (Battery.percentage >= root.goal)
            return "Reached";
        if (!Battery.isPluggedIn)
            return "When plugged in";
        return Battery.isCharging ? ChargeLimit.formatTimeTo(root.goal) : "";
    }

    implicitHeight: 148
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    scale: pressed ? 0.95 : 1

    Behavior on scale {
        NumberAnimation {
            duration: 350
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animation.expressiveFastSpatial
        }
    }

    Canvas {
        id: liquid

        anchors.fill: parent
        opacity: root.selected ? 1 : root.containsMouse ? 0.75 : 0.5

        readonly property bool flowing: root.selected && Battery.isCharging
        property real level: Math.min(1, Battery.percentage / root.goal)
        property color fillColor: root.selected ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSecondaryContainer
        readonly property color trackColor: Appearance.colors.colSurfaceContainerHighest

        onLevelChanged: requestPaint()
        onFlowingChanged: requestPaint()
        onFillColorChanged: requestPaint()
        onTrackColorChanged: requestPaint()

        Behavior on level {
            animation: Appearance.animation.elementMoveSlow.numberAnimation.createObject(this)
        }
        Behavior on fillColor {
            animation: Appearance.animation.elementMove.colorAnimation.createObject(this)
        }

        FrameAnimation {
            running: liquid.flowing
            onTriggered: liquid.requestPaint()
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.beginPath();
            ctx.roundedRect(0, 0, width, height, root.cornerRadius, root.cornerRadius);
            ctx.clip();
            ctx.fillStyle = trackColor;
            ctx.fillRect(0, 0, width, height);

            const amplitude = flowing ? 4 : 0;
            const wavelength = 80;
            const phase = Date.now() / 400;
            const surface = height * (1 - level);
            ctx.fillStyle = fillColor;
            ctx.beginPath();
            ctx.moveTo(0, height);
            for (let x = 0; x <= width; x += 2)
                ctx.lineTo(x, surface + amplitude * Math.sin(x / wavelength * 2 * Math.PI + phase));
            ctx.lineTo(width, height);
            ctx.fill();
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.cornerRadius
        color: "transparent"
        border.width: 2
        border.color: Appearance.colors.colPrimary
        visible: root.selected
    }

    MaterialSymbol {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        text: root.selected ? "check_circle" : root.symbol
        fill: 1
        iconSize: 22
        color: root.selected ? Appearance.colors.colPrimary : root.foreground
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 16
        spacing: 0

        Text {
            text: Math.round(root.goal * 100) + "%"
            color: root.foreground
            font.family: Appearance.font.family.main
            font.pixelSize: 32
            font.weight: Font.Bold
        }

        Text {
            text: root.label
            color: root.foreground
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.smallPlus
        }

        Text {
            visible: text !== ""
            text: root.timeText
            color: root.foreground
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.smaller
        }
    }
}
