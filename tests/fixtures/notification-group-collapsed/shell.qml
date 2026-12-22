import Quickshell
import QtQuick
import qs.modules.controlCenter.notifications

/**
 * Counts the notification rows a group builds, collapsed and expanded. `visible: false` does
 * not stop a Repeater from building its delegates, so a hidden expanded list would build a row
 * per stored notification every time the control center opens. Rows are counted because timings
 * vary by machine.
 */
ShellRoot {
    FloatingWindow {
        id: window

        implicitWidth: 420
        implicitHeight: 600
        visible: true

        readonly property int notificationCount: 40

        readonly property var notifications: {
            const list = [];
            for (let i = 0; i < notificationCount; i++)
                list.push({
                    notificationId: i,
                    appName: "Fixture",
                    appIcon: "",
                    desktopEntry: "fixture",
                    summary: `Summary ${i}`,
                    body: `Body ${i}`,
                    image: "",
                    actions: [],
                    urgency: 1,
                    time: 1787400000000 + i
                });
            return list;
        }

        readonly property var group: ({
            key: "fixture",
            appName: "Fixture",
            appIcon: "",
            notifications: notifications,
            latestNotification: notifications[notificationCount - 1],
            count: notificationCount
        })

        // Duck-typed because QML adds a generated suffix to the type name.
        function isNotificationRow(item: QtObject): bool {
            return "notif" in item && "showExpandChevron" in item && "compact" in item;
        }

        function countRows(item: QtObject): int {
            let total = isNotificationRow(item) ? 1 : 0;
            for (const child of item.children)
                total += countRows(child);
            return total;
        }

        NotificationGroup {
            id: group

            width: parent.width
            group: window.group
        }

        // On a timer because Qt.quit() in Component.onCompleted runs before the engine has
        // connected to the quit signal, and the shell stays up.
        Timer {
            interval: 1
            running: true

            onTriggered: {
                console.log(`ROWS collapsed=${window.countRows(group)} stored=${window.notificationCount}`);
                group.expanded = true;
                console.log(`ROWS expanded=${window.countRows(group)} stored=${window.notificationCount}`);
                Qt.quit();
            }
        }
    }
}
