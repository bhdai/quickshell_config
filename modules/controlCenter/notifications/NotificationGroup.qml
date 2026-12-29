import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.services

/**
 * Several notifications from one app. Collapsed, the header and the first three rows touch and
 * read as one card. Opening it animates `split`, which parts and rounds those same surfaces.
 */
Item {
    id: root

    property var group
    property bool popup: false
    property bool expanded: false
    property real corner: Appearance.rounding.large
    property color surface: Appearance.colors.colBackgroundSurfaceContainerHigh
    // Asks for the whole group to go.
    signal closeRequested

    readonly property int previewCount: 3
    readonly property int innerCorner: 4
    readonly property var notifications: root.group?.notifications ?? []
    readonly property var latest: root.group?.latestNotification ?? null
    readonly property int count: root.notifications.length

    property real split: root.expanded ? 1 : 0
    // The curve overshoots, which suits the heights but not the corners.
    readonly property real progress: Math.max(0, Math.min(1, root.split))
    Behavior on split {
        NumberAnimation {
            duration: 480
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animation.expressiveDefaultSpatial
        }
    }

    function mix(from: real, to: real, amount: real): real {
        return from + (to - from) * amount;
    }

    implicitHeight: column.implicitHeight

    SwipeStack {
        id: swipeStack
    }

    HoverHandler {
        id: hover
    }

    // Collapsed, the rows are not interactive and a click anywhere opens the group.
    TapHandler {
        id: tap
        enabled: !root.expanded
        onTapped: root.expanded = true
    }

    Column {
        id: column
        width: parent.width

        SwipeItem {
            id: header
            width: parent.width
            stack: swipeStack
            slot: 0
            gap: 3 * root.split
            swipeEnabled: root.expanded
            onDismissed: root.closeRequested()

            Rectangle {
                width: header.width
                implicitHeight: 58
                color: root.surface
                topLeftRadius: root.corner
                topRightRadius: root.corner
                bottomLeftRadius: root.mix(root.innerCorner * root.progress, root.corner, header.lift)
                bottomRightRadius: bottomLeftRadius

                TapHandler {
                    enabled: root.expanded
                    onTapped: root.expanded = false
                }

                NotificationIcon {
                    x: 14
                    y: 12
                    notif: root.latest
                    morphed: tap.pressed || root.expanded
                    showDot: !root.popup && (root.group?.isNew ?? false)
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 66
                    anchors.right: controls.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: `${root.latest?.appName ?? ""}  ·  ${Notifications.relativeTime(root.latest?.time ?? 0)}`
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Appearance.colors.colOnSurfaceVariant
                    font.family: Appearance.font.family.main
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.weight: Font.Medium
                }

                Row {
                    id: controls
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    MorphButton {
                        size: 28
                        symbol: "close"
                        visible: opacity > 0
                        opacity: hover.hovered ? 1 : 0
                        colBackground: Appearance.colors.colSurfaceContainerHighest
                        colForeground: Appearance.colors.colOnSurface
                        onClicked: root.closeRequested()

                        Behavior on opacity {
                            NumberAnimation { duration: 120 }
                        }
                    }
                    MorphButton {
                        size: 28
                        text: `${root.count}`
                        symbol: "expand_more"
                        symbolRotation: root.expanded ? 180 : 0
                        onClicked: root.expanded = !root.expanded
                    }
                }
            }
        }

        Repeater {
            // Only the previews while collapsed, so that opening the control center does not build
            // a card for every stored notification.
            model: ScriptModel {
                values: root.expanded || root.split > 0 ? root.notifications : root.notifications.slice(0, root.previewCount)
            }

            SwipeItem {
                id: row

                required property var modelData
                required property int index
                readonly property bool last: index === root.count - 1
                readonly property bool lastPreview: index === Math.min(root.count, root.previewCount) - 1

                width: column.width
                stack: swipeStack
                slot: index + 1
                gap: last ? 0 : 3 * root.split
                swipeEnabled: root.expanded
                onDismissed: Notifications.discardNotifications([modelData])

                NotificationCard {
                    width: row.width
                    notif: row.modelData
                    showApp: false
                    interactive: root.expanded
                    split: root.split
                    previewHeight: row.index >= root.previewCount ? 0 : row.lastPreview ? 36 : 22
                    surface: root.surface
                    topCorner: root.mix(root.innerCorner * root.progress, root.corner, row.lift)
                    bottomCorner: root.mix(root.mix(row.lastPreview ? root.corner : 0, row.last ? root.corner : root.innerCorner, root.progress), root.corner, row.lift)
                    onCloseRequested: row.dismiss(1)
                }
            }
        }
    }
}
