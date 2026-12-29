import QtQuick
import qs.modules.common

/// A pill whose corners tighten and which widens slightly while pressed.
Rectangle {
    id: root

    property string text
    property string symbol
    property real symbolRotation: 0
    property real size: 32
    property color colBackground: Appearance.colors.colSecondaryContainer
    property color colForeground: Appearance.colors.colOnSecondaryContainer
    signal clicked

    implicitHeight: size
    implicitWidth: Math.max(size, content.implicitWidth + (text ? 24 : 0)) + (area.pressed && text ? 6 : 0)
    radius: area.pressed ? 8 : size / 2
    color: colBackground

    Behavior on radius {
        SpringAnimation { spring: 5; damping: 0.35 }
    }
    Behavior on implicitWidth {
        SpringAnimation { spring: 5; damping: 0.35 }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.colForeground
        opacity: area.pressed ? 0.16 : area.containsMouse ? 0.08 : 0

        Behavior on opacity {
            NumberAnimation { duration: 120 }
        }
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 4

        Text {
            visible: root.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            textFormat: Text.PlainText
            color: root.colForeground
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.smaller
            font.weight: Font.Medium
        }

        MaterialSymbol {
            visible: root.symbol !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.symbol
            iconSize: root.size * 0.58
            color: root.colForeground
            rotation: root.symbolRotation

            Behavior on rotation {
                SpringAnimation { spring: 4; damping: 0.3 }
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
