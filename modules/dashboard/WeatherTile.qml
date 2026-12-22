import QtQuick
import qs.modules.common
import qs.modules.common.widgets

/**
 * A weather tile: header, large figure with a small unit, and a caption that interprets the
 * figure.
 */
Rectangle {
    id: root

    property string symbol
    property string label
    property string figure
    property string unit
    property string caption
    // Drawn over the tile's padded inner area.
    default property alias extra: extraContainer.data
    // Drawn under the text and across the whole tile, including its corners.
    property alias backdrop: backdropContainer.data

    color: Appearance.colors.colLayer1
    radius: Appearance.rounding.small

    Item {
        id: backdropContainer
        anchors.fill: parent
    }

    Item {
        anchors.fill: parent
        anchors.margins: 10

        Row {
            id: head
            spacing: 4
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right

            // Filled and in the full foreground colour because some tiles paint a backdrop
            // behind it. Do not go below 20, the smallest optical size Material Symbols ships:
            // under that the detailed glyphs lose their strokes.
            MaterialSymbol {
                id: glyph
                text: root.symbol
                iconSize: 24
                fill: 1
                color: Appearance.colors.colOnLayer2
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                width: parent.width - glyph.width - parent.spacing
                elide: Text.ElideRight
                text: root.label
                font.family: Appearance.font.family.main
                font.pixelSize: Appearance.font.pixelSize.normal
                font.weight: Font.DemiBold
                color: Appearance.colors.colOnLayer2
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Row {
            anchors.left: parent.left
            // Centred in the space between the header and the caption.
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: (head.height - captionText.height) / 2
            spacing: 1

            Text {
                text: root.figure
                font.family: Appearance.font.family.main
                font.pixelSize: 40
                color: Appearance.colors.colOnLayer2
                anchors.bottom: parent.bottom
            }

            Text {
                text: root.unit
                font.family: Appearance.font.family.main
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colSubtext
                anchors.bottom: parent.bottom
                // Lines the unit up with the figure's digits; the offset depends on the
                // figure's size.
                anchors.bottomMargin: 7
            }
        }

        Item {
            id: extraContainer
            anchors.fill: parent
        }

        Text {
            id: captionText
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            text: root.caption
            elide: Text.ElideRight
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.colors.colSubtext
        }
    }
}
