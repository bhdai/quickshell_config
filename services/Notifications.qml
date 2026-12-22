pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "notification_retention.js" as Retention
import "notification_body.js" as Body

/**
 * Provides extra features not in Quickshell.Services.Notifications:
 *  - Persistent storage, bounded by notification_retention.js
 *  - Popup notifications, with timeout
 *  - The `transient` hint: such a notification is never stored, leaves the list once its popup
 *    closes, and is dropped outright while silent
 */
Singleton {
    id: root
    component Notif: QtObject {
        id: wrapper
        required property int notificationId
        property Notification notification
        property list<var> actions: notification?.actions.map(action => ({
                    "identifier": action.identifier,
                    "text": action.text
                })) ?? []
        property bool popup: false
        property string appIcon: notification?.appIcon ?? ""
        property string appName: notification?.appName ?? ""
        property string desktopEntry: notification?.desktopEntry ?? ""
        property string body: notification?.body ?? ""
        property string image: notification?.image ?? ""
        property string summary: notification?.summary ?? ""
        property double time
        property string urgency: notification?.urgency.toString() ?? "normal"
        property bool isTransient: notification?.transient ?? false

        property int timeout: -1
        property int timeLeft: 0
        onTimeoutChanged: timeLeft = timeout

        property var internalTimer: Timer {
            property bool isPaused: false
            interval: 50
            repeat: true
            running: wrapper.popup && wrapper.timeout > 0 && !isPaused

            onTriggered: {
                wrapper.timeLeft -= interval;
                if (wrapper.timeLeft <= 0) {
                    wrapper.timeLeft = 0;
                    root.timeoutNotification(wrapper.notificationId);
                    stop();
                }
            }
        }

        function setPaused(paused) {
            internalTimer.isPaused = paused;
        }

        // Emitted while the notification's properties are still readable, unlike the change to
        // null that follows once it is deleted.
        property Connections closeWatcher: Connections {
            target: wrapper.notification
            function onClosed(): void {
                if (root.forget([wrapper], false))
                    notifFileView.setText(root.stringifyList(root.list));
            }
        }
    }

    // Removes wrappers from the list and destroys them. `dismiss` closes them on the server too,
    // and must be false when the server is what closed them. Returns whether any was still
    // listed; the caller writes the file.
    function forget(dropped: var, dismiss: bool): bool {
        const listedIds = new Set(root.list.map(notif => notif.notificationId));
        dropped = dropped.filter(notif => listedIds.has(notif.notificationId));
        if (dropped.length === 0)
            return false;

        // The list goes first: dismiss() re-enters here through the closed signal, and finds
        // nothing left to drop.
        const droppedIds = new Set(dropped.map(notif => notif.notificationId));
        root.list = root.list.filter(notif => !droppedIds.has(notif.notificationId));
        for (const notif of dropped) {
            // A popup still fading out goes on showing these after the server deletes the
            // notification they are bound to, so the bindings are replaced by their values.
            for (const name of ["actions", "appIcon", "appName", "body", "image", "summary"])
                notif[name] = notif[name];
            if (dismiss)
                notif.notification?.dismiss();
            root.discard(notif.notificationId);
            // Long enough for the popup's exit transition to finish with it.
            notif.destroy(1000);
        }
        return true;
    }

    function styledBody(body: string): string {
        return Body.styledBody(body);
    }

    function previewBody(body: string): string {
        return Body.previewBody(body);
    }

    function notifToJSON(notif) {
        return {
            "notificationId": notif.notificationId,
            "actions": notif.actions,
            "appIcon": notif.appIcon,
            "appName": notif.appName,
            "desktopEntry": notif.desktopEntry,
            "body": notif.body,
            "image": notif.image,
            "summary": notif.summary,
            "time": notif.time,
            "urgency": notif.urgency
        };
    }
    function notifToString(notif) {
        return JSON.stringify(notifToJSON(notif), null, 2);
    }

    function stringifyList(list) {
        return JSON.stringify(Retention.persistable(list).map(notif => notifToJSON(notif)), null, 2);
    }

    // Drops what has aged or been pushed out of history, dismissing any the server still tracks
    // so their senders hear they are gone. Returns whether anything was dropped; the caller
    // writes the file.
    function prune(): bool {
        const kept = Retention.retain(root.list, Date.now());
        if (kept.length === root.list.length)
            return false;
        const keptIds = new Set(kept.map(notif => notif.notificationId));
        root.forget(root.list.filter(notif => !keptIds.has(notif.notificationId)), true);
        return true;
    }

    // Opening the control center is when the list is read, so a session that receives nothing
    // for a day still sees its history trimmed.
    onControlCenterOpenChanged: {
        if (controlCenterOpen && prune())
            notifFileView.setText(stringifyList(root.list));
    }

    property bool silent: false
    property bool controlCenterOpen: false
    property var filePath: `${Quickshell.env("HOME")}/.cache/notifications/notifications.json`
    property list<Notif> list: []
    property var popupList: list.filter(notif => notif.popup)
    property bool popupInhibited: false || silent || controlCenterOpen
    property var listArray: list.map(notif => notif)

    function getGroupKey(notif) {
        if (notif.desktopEntry && notif.desktopEntry !== "")
            return notif.desktopEntry.toLowerCase();
        return notif.appName.toLowerCase();
    }

    property var groupedList: {
        const groups = {};
        const order = [];
        for (const notif of root.list) {
            const key = getGroupKey(notif);
            if (!groups[key]) {
                groups[key] = {
                    key: key,
                    appName: notif.appName,
                    appIcon: notif.appIcon,
                    notifications: [],
                    latestNotification: notif,
                    count: 0
                };
                order.push(key);
            }
            groups[key].notifications.push(notif);
            groups[key].count++;
            if (notif.time > groups[key].latestNotification.time) {
                groups[key].latestNotification = notif;
                groups[key].appName = notif.appName;
                groups[key].appIcon = notif.appIcon;
            }
        }
        return order.map(key => groups[key]);
    }

    function discardGroup(groupKey) {
        root.forget(root.list.filter(n => getGroupKey(n) === groupKey), true);
        notifFileView.setText(stringifyList(root.list));
    }

    Component {
        id: notifComponent
        Notif {}
    }

    // Quickshell's notification IDs starts at 1 on each run, while saved notifications
    // can already contain higher IDs. This is for avoiding id collisions
    property int idOffset
    signal initDone
    signal notify(notification: var)
    signal discard(id: int)
    signal discardAll
    signal timeout(id: var)

    NotificationServer {
        id: notifServer
        actionIconsSupported: true
        actionsSupported: true
        inlineReplySupported: false
        bodyHyperlinksSupported: true
        bodyImagesSupported: false
        bodyMarkupSupported: true
        bodySupported: true
        imageSupported: true
        keepOnReload: false
        persistenceSupported: true

        onNotification: notification => {
            if (notification.transient && root.silent) {
                notification.dismiss();
                return;
            }
            notification.tracked = true;
            const newNotifObject = notifComponent.createObject(root, {
                "notificationId": notification.id + root.idOffset,
                "notification": notification,
                "time": Date.now()
            });
            root.list = [newNotifObject, ...root.list];
            root.prune();

            // Popup
            if (!root.popupInhibited) {
                newNotifObject.popup = true;
                if (notification.expireTimeout != 0) {
                    newNotifObject.timeout = notification.expireTimeout < 0 ? 5000 : notification.expireTimeout;
                }
            }

            root.notify(newNotifObject);
            // console.log(notifToString(newNotifObject));
            notifFileView.setText(stringifyList(root.list));
        }
    }

    function discardNotification(id) {
        console.log("[Notifications] Discarding notification with ID: " + id);
        if (root.forget(root.list.filter(notif => notif.notificationId === id), true))
            notifFileView.setText(stringifyList(root.list));
    }

    function discardAllNotifications() {
        root.forget([...root.list], true);
        notifFileView.setText(stringifyList(root.list));
        root.discardAll();
    }

    function hideNotificationPopup(id) {
        const index = root.list.findIndex(notif => notif.notificationId === id);
        if (index !== -1) {
            if (root.list[index].isTransient) {
                root.discardNotification(id);
                return;
            }
            root.list[index].popup = false;
        }
    }

    function timeoutNotification(id) {
        const index = root.list.findIndex(notif => notif.notificationId === id);
        if (root.list[index]?.isTransient) {
            root.timeout(id);
            root.discardNotification(id);
            return;
        }
        if (root.list[index] != null)
            root.list[index].popup = false;
        root.timeout(id);
    }

    function timeoutAll() {
        root.popupList.forEach(notif => {
            root.timeout(notif.notificationId);
        });
        root.popupList.forEach(notif => {
            notif.popup = false;
        });
    }

    function attemptInvokeAction(id, notifIdentifier) {
        console.log("[Notifications] Attempting to invoke action with identifier: " + notifIdentifier + " for notification ID: " + id);
        const notifServerIndex = notifServer.trackedNotifications.values.findIndex(notif => notif.id + root.idOffset === id);
        console.log("Notification server index: " + notifServerIndex);
        if (notifServerIndex !== -1) {
            const notifServerNotif = notifServer.trackedNotifications.values[notifServerIndex];
            const action = notifServerNotif.actions.find(action => action.identifier === notifIdentifier);
            console.log("Action found: " + JSON.stringify(action));
            if (!action)
                return;
            action.invoke();
            if (!notifServerNotif.resident) {
                root.discardNotification(id);
            }
        } else {
            console.log("Notification not found in server: " + id);
        }
    }

    function refresh() {
        notifFileView.reload();
    }

    Component.onCompleted: {
        refresh();
    }

    FileView {
        id: notifFileView
        path: Qt.resolvedUrl(filePath)
        onLoaded: {
            const entries = Retention.parseHistory(notifFileView.text());
            if (entries === null)
                console.warn("[Notifications] History file is malformed, starting empty");
            const replaced = [...root.list];
            root.list = (entries ?? []).map(notif => {
                return notifComponent.createObject(root, {
                    "notificationId": notif.notificationId,
                    "actions": [] // Notification actions are meaningless if they're not tracked by the server or the sender is dead
                    ,
                    "appIcon": notif.appIcon,
                    "appName": notif.appName,
                    "desktopEntry": notif.desktopEntry ?? "",
                    "body": notif.body,
                    "image": notif.image,
                    "summary": notif.summary,
                    "time": notif.time,
                    "urgency": notif.urgency
                });
            });
            for (const notif of replaced)
                notif.destroy();
            // Find largest notificationId
            let maxId = 0;
            root.list.forEach(notif => {
                maxId = Math.max(maxId, notif.notificationId);
            });

            console.log("[Notifications] File loaded");
            root.idOffset = maxId;
            if (root.prune())
                notifFileView.setText(stringifyList(root.list));
            root.initDone();
        }
        onLoadFailed: error => {
            if (error == FileViewError.FileNotFound) {
                console.log("[Notifications] File not found, creating new file.");
                root.list = [];
                notifFileView.setText(stringifyList(root.list));
            } else {
                console.log("[Notifications] Error loading file: " + error);
            }
        }
    }
}
