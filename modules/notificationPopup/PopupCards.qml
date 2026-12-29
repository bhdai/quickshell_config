import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.controlCenter.notifications
import qs.services
import "../../services/notification_view.js" as View

/// The popups on screen: a card per app for up to three apps, and a count of the rest.
Item {
    id: root

    readonly property int limit: 3
    readonly property var groups: Notifications.popupGroups.slice(0, root.limit)
    readonly property int hiddenCount: Notifications.popupGroups.length - root.groups.length

    // Kept apart from `groups` because a card outlives its popups while it animates out.
    property var cards: []
    onGroupsChanged: root.cards = View.mergeCards(root.cards, root.groups)

    function removeCard(key: string): void {
        root.cards = root.cards.filter(card => card.key !== key);
    }

    implicitHeight: column.implicitHeight + (moreButton.visible ? moreButton.height + 8 : 0)

    SwipeStack {
        id: swipeStack
    }

    Column {
        id: column
        width: parent.width

        Repeater {
            model: ScriptModel {
                values: root.cards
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
                arrives: true
                folding: modelData?.leaving ?? false
                swipeEnabled: !(grouped && cardLoader.item?.expanded)
                onFolded: root.removeCard(modelData.key)
                onDismissed: {
                    const notifications = group.notifications;
                    root.removeCard(modelData.key);
                    Notifications.discardNotifications(notifications);
                }

                // Also when a notification joins the group, because it arrives with its timer
                // running even if the pointer is already here.
                function holdTimers(): void {
                    for (const notif of group?.notifications ?? []) {
                        if (hover.hovered)
                            notif.timeLeft = notif.timeout;
                        notif.setPaused(hover.hovered);
                    }
                }
                onGroupChanged: holdTimers()

                // A card destroyed under the pointer never reports the hover ending.
                Component.onDestruction: {
                    for (const notif of group?.notifications ?? [])
                        notif?.setPaused(false);
                }

                Loader {
                    id: cardLoader
                    width: entry.width
                    sourceComponent: entry.grouped ? groupComponent : cardComponent

                    HoverHandler {
                        id: hover
                        onHoveredChanged: entry.holdTimers()
                    }
                }

                Component {
                    id: groupComponent

                    NotificationGroup {
                        popup: true
                        group: entry.group
                        onCloseRequested: entry.dismiss(1)
                    }
                }
                Component {
                    id: cardComponent

                    NotificationCard {
                        popup: true
                        notif: entry.group?.latestNotification
                        onCloseRequested: entry.dismiss(1)
                    }
                }
            }
        }
    }

    MorphButton {
        id: moreButton
        visible: root.hiddenCount > 0
        anchors.right: parent.right
        y: column.implicitHeight
        size: 34
        text: `+${root.hiddenCount} more`
        symbol: "expand_more"
        colBackground: Appearance.colors.colPrimaryContainer
        colForeground: Appearance.colors.colOnPrimaryContainer
        onClicked: Notifications.controlCenterRequested(true)
    }
}
