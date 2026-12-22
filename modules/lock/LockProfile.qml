import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.widgets

/**
 * The avatar, the username and the resting copy that collapses when the authentication area
 * reveals.
 */
Column {
    id: root

    // The path that SDDM, GDM and LightDM also read.
    readonly property url avatarSource: `${Directories.home}/.face`

    property bool detailsVisible: true

    spacing: Appearance.font.pixelSize.small

    ClippingRectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        implicitWidth: Appearance.sizes.lockAvatar
        implicitHeight: Appearance.sizes.lockAvatar
        radius: width / 2
        color: Appearance.colors.colPrimaryContainer

        // Shown when ~/.face is missing or unreadable.
        MaterialSymbol {
            anchors.centerIn: parent
            visible: face.status !== Image.Ready
            text: "person"
            iconSize: Appearance.sizes.lockAvatar * 0.55
            fill: 1
            color: Appearance.colors.colOnPrimaryContainer
        }

        Image {
            id: face

            anchors.fill: parent
            source: root.avatarSource
            visible: status === Image.Ready
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: width
            sourceSize.height: height
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Quickshell.env("USER")
        color: Appearance.colors.colOnLayer0
        font.family: Appearance.font.family.main
        font.pixelSize: Appearance.font.pixelSize.large
        font.weight: Font.DemiBold
    }

    Item {
        id: details

        anchors.horizontalCenter: parent.horizontalCenter
        implicitWidth: restingCopy.implicitWidth
        implicitHeight: root.detailsVisible ? restingCopy.implicitHeight : 0
        clip: true
        opacity: root.detailsVisible ? 1 : 0

        Behavior on implicitHeight {
            NumberAnimation {
                duration: Appearance.animation.compositionAppear.riseDuration
                easing.type: Appearance.animation.compositionAppear.type
                easing.bezierCurve: Appearance.animation.compositionAppear.bezierCurve
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.animation.compositionAppear.duration
                easing.type: Appearance.animation.compositionAppear.type
                easing.bezierCurve: Appearance.animation.compositionAppear.bezierCurve
            }
        }

        Column {
            id: restingCopy

            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Appearance.font.pixelSize.smallest / 2

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Locked"
                color: Appearance.colors.colOnSurfaceVariant
                font.family: Appearance.font.family.main
                font.pixelSize: Appearance.font.pixelSize.small
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Press any key or click to unlock"
                color: Appearance.colors.colOnSurfaceVariant
                font.family: Appearance.font.family.main
                font.pixelSize: Appearance.font.pixelSize.small
            }
        }
    }
}
