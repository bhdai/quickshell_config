import QtQuick
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root

    implicitHeight: 92
    scale: 0.85
    opacity: 0
    Component.onCompleted: {
        scale = 1;
        opacity = 1;
    }

    Behavior on scale {
        SpringAnimation { spring: 3; damping: 0.25; epsilon: 0.002 }
    }
    Behavior on opacity {
        NumberAnimation { duration: 200 }
    }

    CookieShape {
        id: cookie
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        width: 56
        height: 56
        color: Appearance.colors.colTertiaryContainer

        RotationAnimation on rotation {
            from: -90
            to: 0
            duration: 900
            easing.type: Easing.OutBack
        }
    }

    MaterialSymbol {
        anchors.centerIn: cookie
        text: "trophy"
        fill: 1
        iconSize: 28
        color: Appearance.colors.colOnTertiaryContainer
    }

    Column {
        anchors.left: cookie.right
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            text: "You're all caught up"
            color: Appearance.colors.colOnSurface
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.normal
            font.weight: Font.DemiBold
        }
        Text {
            text: "Notifications stay here for 24 hours"
            color: Appearance.colors.colOnSurfaceVariant
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.smaller
        }
    }
}
