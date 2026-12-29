import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import "../../../services/notification_view.js" as View

/// The notification history: a card per app, with what is new above what is not. As tall as its
/// content up to `maxPanelHeight`, then it scrolls.
Rectangle {
    id: root

    property real maxPanelHeight: 600

    readonly property int margin: 12
    readonly property int itemGap: 8
    readonly property bool empty: Notifications.list.length === 0

    // Written by arrange(). It lasts as long as the panel, so groups settle on the next open.
    readonly property var arrangement: ({})
    readonly property var sections: View.arrange(Notifications.groupedList, root.arrangement)
    readonly property var entries: {
        const asEntry = group => ({ key: group.key, group: group });
        const { fresh, earlier } = root.sections;
        const heading = fresh.length > 0 && earlier.length > 0 ? [{ key: "heading:earlier", group: null }] : [];
        return [...fresh.map(asEntry), ...heading, ...earlier.map(asEntry)];
    }

    color: Appearance.colors.colLayer0
    radius: 20
    border.width: 1
    border.color: Appearance.m3colors.m3outlineVariant

    // Held when the list empties, so that the panel shrinks from there to the empty state.
    property real listHeight: 0
    property real emptiness: root.empty ? 1 : 0
    Behavior on emptiness {
        NumberAnimation {
            duration: 380
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animation.expressiveDefaultSpatial
        }
    }
    readonly property real filledHeight: Math.min(root.maxPanelHeight, flickable.y + root.listHeight + root.margin)
    readonly property real emptyHeight: flickable.y + 92
    implicitHeight: Math.round(root.filledHeight + (root.emptyHeight - root.filledHeight) * root.emptiness)

    // The cards fly out first, and only then does the list change.
    property var sweptNotifications: []
    readonly property bool sweeping: root.sweptNotifications.length > 0

    function finishSweep(): void {
        Notifications.clear(root.sweptNotifications);
        root.sweptNotifications = [];
    }

    Timer {
        interval: 620
        running: root.sweeping
        onTriggered: root.finishSweep()
    }

    // The panel is destroyed with the control center, which can close during the sweep.
    Component.onDestruction: {
        if (root.sweeping)
            root.finishSweep();
    }

    Item {
        id: header
        x: root.margin
        y: root.margin
        width: parent.width - 2 * root.margin
        height: 34

        Text {
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            text: root.sections.fresh.length > 0 ? "New" : "Notifications"
            color: Appearance.colors.colOnSurface
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.normal
            font.weight: Font.DemiBold
        }

        MorphButton {
            id: clearButton
            readonly property bool undoes: Notifications.cleared.length > 0

            anchors.right: parent.right
            visible: undoes || !root.empty
            size: 34
            text: undoes ? "Undo" : "Clear all"
            symbol: undoes ? "undo" : "clear_all"
            colBackground: undoes ? Appearance.colors.colTertiaryContainer : Appearance.colors.colSecondaryContainer
            colForeground: undoes ? Appearance.colors.colOnTertiaryContainer : Appearance.colors.colOnSecondaryContainer
            onClicked: {
                if (undoes)
                    Notifications.undoClear();
                else if (!root.sweeping)
                    root.sweptNotifications = [...Notifications.list];
            }

            Rectangle {
                visible: clearButton.undoes
                x: 14
                y: parent.height - 6
                width: (parent.width - 28) * Notifications.undoLeft
                height: 3
                radius: 1.5
                color: clearButton.colForeground
            }
        }
    }

    Loader {
        y: flickable.y - 4
        width: parent.width
        active: root.empty
        sourceComponent: NotificationsEmpty {}
    }

    Flickable {
        id: flickable
        // As wide as the panel, so that a swiped card is cut at the panel's edge and not before.
        x: 1
        y: header.y + header.height + root.itemGap
        width: root.width - 2
        height: Math.max(0, root.height - y - root.margin)
        contentHeight: column.implicitHeight - root.itemGap
        clip: true
        boundsBehavior: Flickable.DragOverBounds

        SwipeStack {
            id: swipeStack
        }

        Column {
            id: column
            x: root.margin - 1
            width: root.width - 2 * root.margin
            onImplicitHeightChanged: {
                if (!root.empty)
                    root.listHeight = implicitHeight - root.itemGap;
            }

            Repeater {
                model: ScriptModel {
                    values: root.entries
                    objectProp: "key"
                }

                SwipeItem {
                    id: entry

                    required property var modelData
                    required property int index
                    readonly property var group: modelData?.group ?? null
                    readonly property bool grouped: (group?.count ?? 0) > 1

                    width: column.width
                    stack: swipeStack
                    slot: index
                    gap: root.itemGap
                    sweeping: root.sweeping
                    // An open group's cards are swiped one by one.
                    swipeEnabled: group !== null && !(grouped && cardLoader.item?.expanded)
                    onDismissed: Notifications.discardNotifications(group.notifications)

                    Loader {
                        id: cardLoader
                        width: entry.width
                        sourceComponent: entry.group === null ? headingComponent : entry.grouped ? groupComponent : cardComponent
                    }

                    Component {
                        id: headingComponent

                        Item {
                            implicitHeight: 24

                            Text {
                                x: 6
                                anchors.bottom: parent.bottom
                                text: "Earlier"
                                color: Appearance.colors.colOnSurfaceVariant
                                font.family: Appearance.font.family.main
                                font.pixelSize: Appearance.font.pixelSize.smallPlus
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                    Component {
                        id: groupComponent

                        NotificationGroup {
                            group: entry.group
                            corner: Appearance.rounding.normal
                            surface: Appearance.colors.colLayer2
                            onCloseRequested: entry.dismiss(1)
                        }
                    }
                    Component {
                        id: cardComponent

                        NotificationCard {
                            notif: entry.group?.latestNotification
                            corner: Appearance.rounding.normal
                            surface: Appearance.colors.colLayer2
                            onCloseRequested: entry.dismiss(1)
                        }
                    }
                }
            }
        }
    }
}
