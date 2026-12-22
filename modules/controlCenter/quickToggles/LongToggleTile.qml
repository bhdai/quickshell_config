import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

/**
 * Wide control-center tile with two press targets: the icon container emits `iconClicked()`,
 * the rest emits `bodyClicked()`. A subtitle that does not fit scrolls.
 */
GroupButton {
    id: root

    // Not `icon`: AbstractButton already declares that name as FINAL.
    property string iconSource
    property string title
    property string subtitle

    signal iconClicked
    signal bodyClicked

    // GroupButton's default grows edge buttons less, but both tiles of a two-tile row are at an
    // edge, and ButtonGroup already halves what an edge button gains.
    clickedWidth: baseWidth + 16
    // Equal on both axes, and the tile's height is derived from them, so that the gap around the
    // icon container is the same on every side.
    horizontalPadding: 6
    verticalPadding: 6
    // Derived rather than taken from rounding.full, whose 9999 would spend most of the animation
    // on values that are already clamped.
    buttonRadius: toggled ? Appearance.rounding.large : baseHeight / 2
    buttonRadiusPressed: Appearance.rounding.normal

    // GroupButton fills a toggled button with the accent. Here only the icon container does that.
    colBackgroundToggled: Appearance.colors.colLayer2
    colBackgroundToggledHover: Appearance.colors.colLayer2Hover
    colBackgroundToggledActive: Appearance.colors.colLayer2Active

    onClicked: {
        // Everything left of the container's trailing edge is the icon target, including the padding
        // around it.
        const local = iconContainer.mapFromItem(root, root.pressPosition.x, root.pressPosition.y);
        if (local.x <= iconContainer.width)
            root.iconClicked();
        else
            root.bodyClicked();
    }

    contentItem: RowLayout {
        spacing: 10

        Rectangle {
            id: iconContainer
            // Without an alignment the layout stretches the container to the row height and turns the
            // circle into an ellipse.
            Layout.alignment: Qt.AlignVCenter
            // Determines the tile's height, since the title and subtitle are shorter together.
            implicitWidth: 56
            implicitHeight: implicitWidth
            radius: root.toggled ? Appearance.rounding.normal : width / 2
            color: root.toggled ? Appearance.colors.colPrimary : Appearance.colors.colLayer3

            Behavior on radius {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animation.expressiveEffects
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: 200
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animation.expressiveEffects
                }
            }

            CustomIcon {
                anchors.centerIn: parent
                width: 26
                height: 26
                source: root.iconSource
                colorize: true
                color: root.toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer0

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animation.expressiveEffects
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: root.title
                color: Appearance.colors.colOnLayer0
                font.pixelSize: Appearance.font.pixelSize.small
                font.bold: true
                elide: Text.ElideRight
            }

            Item {
                id: subtitleMarquee
                Layout.fillWidth: true
                implicitHeight: subtitleText.implicitHeight
                visible: root.subtitle.length > 0
                clip: true

                readonly property bool overflowing: subtitleText.implicitWidth > width
                readonly property real gap: 24
                readonly property real pixelsPerSecond: 40

                Row {
                    spacing: subtitleMarquee.gap

                    property real offset: 0

                    // The second copy trails one gap behind the first, so restarting after one text plus gap
                    // of travel leaves no seam. Animating x directly would break the binding that parks the
                    // text when it fits.
                    x: subtitleMarquee.overflowing ? -offset : 0

                    NumberAnimation on offset {
                        running: subtitleMarquee.overflowing
                        loops: Animation.Infinite
                        from: 0
                        to: subtitleText.implicitWidth + subtitleMarquee.gap
                        duration: (subtitleText.implicitWidth + subtitleMarquee.gap) / subtitleMarquee.pixelsPerSecond * 1000
                    }

                    Text {
                        id: subtitleText
                        textFormat: Text.PlainText
                        text: root.subtitle
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smaller
                    }

                    Text {
                        visible: subtitleMarquee.overflowing
                        textFormat: Text.PlainText
                        text: subtitleText.text
                        color: subtitleText.color
                        font: subtitleText.font
                    }
                }
            }
        }
    }
}
