import QtQuick
import qs.modules.common

/**
 * One entry in a plot's legend. Hidden when `text` is empty.
 */
Row {
    id: root

    property alias text: label.text
    // A number about this series, such as its peak. The legend's caption says what it means.
    property alias value: valueLabel.text
    property color color: Appearance.colors.colPrimary
    // Whether the plotted line is dashed, so that the swatch matches it.
    property bool dashed: false

    spacing: 4
    visible: root.text !== ""

    // Both swatches share one size so that the choice does not shift the legend.
    Item {
        implicitWidth: 8
        implicitHeight: 8
        anchors.verticalCenter: parent.verticalCenter

        Rectangle {
            anchors.fill: parent
            visible: !root.dashed
            radius: width / 2
            color: root.color
        }

        Row {
            anchors.centerIn: parent
            visible: root.dashed
            spacing: 2

            Rectangle {
                width: 3
                height: 2
                color: root.color
            }

            Rectangle {
                width: 3
                height: 2
                color: root.color
            }
        }
    }

    Text {
        id: label

        font.family: Appearance.font.family.main
        font.pixelSize: Appearance.font.pixelSize.smaller
        color: Appearance.colors.colOnLayer1
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        id: valueLabel

        visible: valueLabel.text !== ""
        font.family: Appearance.font.family.main
        font.pixelSize: Appearance.font.pixelSize.smaller
        font.weight: Font.DemiBold
        color: Appearance.colors.colOnLayer2
        anchors.verticalCenter: parent.verticalCenter
    }
}
