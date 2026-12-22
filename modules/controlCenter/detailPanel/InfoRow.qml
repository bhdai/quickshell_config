import qs.modules.common
import QtQuick
import QtQuick.Layouts

/**
 * A read-only row in a detail subpage's CardGroup. The root is a Rectangle because CardGroup
 * sets the four per-corner radius properties on its children.
 */
Rectangle {
    id: root

    property string label
    property string value

    implicitHeight: 56
    radius: Appearance.rounding.normal
    color: Appearance.colors.colLayer1

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 12

        Text {
            text: root.label
            color: Appearance.colors.colOnLayer1
            font.pixelSize: Appearance.font.pixelSize.small
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: root.value
            color: Appearance.colors.colSubtext
            font.pixelSize: Appearance.font.pixelSize.small
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
        }
    }
}
