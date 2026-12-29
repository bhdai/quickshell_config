import QtQuick
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services

/**
 * One notification, in the history, in a group and as a popup.
 *
 * Inside a group, `split` takes it from a one-line preview of `previewHeight` at 0 to a full card
 * at 1. A click runs the default action, or opens the card when there is none.
 */
Item {
    id: root

    property var notif
    // Whether it draws the app's icon and name, which a group's header does for its rows.
    property bool showApp: true
    property bool popup: false
    property bool interactive: true
    property real split: 1
    property real previewHeight: 0
    property real corner: Appearance.rounding.large
    property real topCorner: corner
    property real bottomCorner: corner
    property color surface: Appearance.colors.colBackgroundSurfaceContainerHigh
    property bool open: false
    signal closeRequested

    readonly property bool critical: root.notif?.critical ?? false
    readonly property bool slim: root.popup && (root.notif?.low ?? false)
    readonly property bool isNew: root.notif?.isNew ?? false
    readonly property var buttons: root.notif?.buttons ?? []
    readonly property bool showButtons: (root.popup || root.open) && root.buttons.length > 0
    readonly property bool expandable: root.open || bodyText.truncated || (!root.popup && root.buttons.length > 0)
    readonly property string time: Notifications.relativeTime(root.notif?.time ?? 0)
    readonly property color colForeground: root.critical ? Appearance.colors.colOnErrorContainer : Appearance.colors.colOnSurface
    readonly property color colSubtle: root.critical ? Appearance.colors.colOnErrorContainer : Appearance.colors.colOnSurfaceVariant
    readonly property color colHoverButton: root.critical ? Appearance.colors.colErrorContainerHover : Appearance.colors.colSurfaceContainerHighest
    readonly property real textX: root.slim ? 52 : root.showApp ? 66 : 66 - 48 * Math.min(1, root.split)

    // The first layout is not a change to animate.
    property bool settled: false
    Component.onCompleted: Qt.callLater(() => root.settled = true)

    property real fullHeight: Math.max(root.slim ? 48 : root.showApp ? 68 : 0, details.implicitHeight + 26)
    Behavior on fullHeight {
        enabled: root.settled
        NumberAnimation {
            duration: 420
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animation.expressiveDefaultSpatial
        }
    }

    implicitHeight: Math.max(0, Math.round(root.previewHeight + (root.fullHeight - root.previewHeight) * root.split))

    Rectangle {
        anchors.fill: parent
        color: {
            const base = root.critical ? Appearance.colors.colErrorContainer : root.surface;
            const strength = !root.interactive ? 0 : tap.pressed ? 0.1 : hover.hovered ? 0.05 : 0;
            return Qt.tint(base, ColorUtils.applyAlpha(root.colForeground, strength));
        }
        topLeftRadius: root.topCorner
        topRightRadius: root.topCorner
        bottomLeftRadius: root.bottomCorner
        bottomRightRadius: root.bottomCorner

        Behavior on color {
            ColorAnimation { duration: 120 }
        }
    }

    HoverHandler {
        id: hover
        enabled: root.interactive
    }

    TapHandler {
        id: tap
        enabled: root.interactive
        onTapped: {
            if (!Notifications.activate(root.notif))
                root.open = !root.open;
        }
    }

    component Label: Text {
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.colSubtle
        font.family: Appearance.font.family.main
        font.pixelSize: Appearance.font.pixelSize.smaller
    }

    Item {
        anchors.fill: parent
        clip: true

        NotificationIcon {
            visible: root.showApp
            x: 14
            y: root.slim ? 10 : 14
            size: root.slim ? 28 : 40
            notif: root.notif
            morphed: tap.pressed
            showDot: root.isNew && !root.popup
        }

        Row {
            x: root.textX
            y: 1
            spacing: 6
            visible: opacity > 0
            opacity: Math.max(0, 1 - root.split * 2.5)

            Label {
                id: previewTitle
                width: Math.min(implicitWidth, (root.width - root.textX) * 0.6)
                text: root.notif?.summary ?? ""
                color: root.colForeground
                font.pixelSize: Appearance.font.pixelSize.smallerPlus
                font.weight: Font.Medium
            }
            Label {
                width: Math.max(0, root.width - root.textX - previewTitle.width - 24)
                text: Notifications.previewBody(root.notif?.body ?? "")
                font.pixelSize: Appearance.font.pixelSize.smallerPlus
            }
        }

        Column {
            id: details
            x: root.textX
            y: 13
            width: root.width - root.textX - 16
            spacing: 3
            visible: opacity > 0
            opacity: Math.max(0, Math.min(1, root.split * 2.5 - 1.5))

            Label {
                visible: root.showApp && !root.slim
                width: parent.width
                text: `${root.notif?.appName ?? ""}  ·  ${root.time}`
            }

            Item {
                width: parent.width
                implicitHeight: Math.max(title.implicitHeight, 20)

                Label {
                    id: title
                    width: parent.width - (thumbnail.visible ? 64 : root.showApp ? 0 : 74)
                    text: root.notif?.summary ?? ""
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    elide: root.open ? Text.ElideNone : Text.ElideRight
                    color: root.colForeground
                    font.pixelSize: Appearance.font.pixelSize.smallPlus
                    font.weight: Font.DemiBold
                }
                Label {
                    visible: !root.showApp && !hover.hovered && !thumbnail.visible
                    anchors.right: parent.right
                    text: root.time
                    color: root.isNew && !root.critical ? Appearance.colors.colPrimary : root.colSubtle
                    font.weight: root.isNew ? Font.Bold : Font.Normal
                }
            }

            Label {
                id: bodyText
                visible: text !== "" && !root.slim
                width: parent.width - (thumbnail.visible ? 64 : 0)
                text: Notifications.styledBody(root.notif?.body ?? "")
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                maximumLineCount: root.open ? 20 : 2
                lineHeight: 1.1
                font.pixelSize: Appearance.font.pixelSize.smallerPlus
            }

            NotificationPicture {
                visible: root.open && thumbnail.ready && thumbnail.wide
                notif: visible ? root.notif : null
                width: parent.width
                height: 150
            }

            Row {
                visible: root.showButtons
                topPadding: 6
                spacing: 6

                Repeater {
                    model: root.showButtons ? root.buttons : []

                    MorphButton {
                        required property var modelData
                        required property int index

                        text: modelData.text
                        colBackground: root.critical ? Appearance.colors.colError : index === 0 ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSecondaryContainer
                        colForeground: root.critical ? Appearance.colors.colOnError : index === 0 ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSecondaryContainer
                        onClicked: Notifications.attemptInvokeAction(root.notif.notificationId, modelData.identifier)
                    }
                }
            }
        }

        NotificationPicture {
            id: thumbnail
            notif: root.split > 0 ? root.notif : null
            visible: ready && !(root.open && wide) && root.split > 0.6
            width: wide ? 52 : 44
            height: wide ? 40 : 44
            x: root.width - width - 14
            y: root.showButtons ? 13 : root.fullHeight - height - 13
        }
    }

    Row {
        x: root.width - width - 10
        y: 8
        spacing: 2
        visible: opacity > 0
        opacity: hover.hovered && root.split > 0.9 ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: 120 }
        }

        MorphButton {
            visible: root.expandable
            size: 28
            symbol: "expand_more"
            symbolRotation: root.open ? 180 : 0
            colBackground: root.colHoverButton
            colForeground: root.colForeground
            onClicked: root.open = !root.open
        }
        MorphButton {
            size: 28
            symbol: "close"
            colBackground: root.colHoverButton
            colForeground: root.colForeground
            onClicked: root.closeRequested()
        }
    }
}
