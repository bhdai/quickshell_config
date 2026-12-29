import QtQuick
import Quickshell.Widgets
import qs.modules.common
import qs.services

/// The picture a sender attached. `ready` stays false for one that is gone, as those a sender held
/// in memory are after a restart.
ClippingRectangle {
    id: root

    property var notif
    readonly property bool ready: image.status === Image.Ready
    // Avatars and other squarish pictures are not worth stretching across a card.
    readonly property bool wide: image.implicitWidth > 1.3 * image.implicitHeight

    color: "transparent"
    radius: Appearance.rounding.small

    Image {
        id: image
        anchors.fill: parent
        source: Notifications.pictureSource(root.notif?.image ?? "")
        sourceSize.width: 760
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
    }
}
