pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "notification_retention.js" as Retention
import "notification_body.js" as Body
import "notification_view.js" as View

/**
 * Adds to Quickshell.Services.Notifications:
 *  - Persistent storage, bounded by notification_retention.js
 *  - Popups with a timeout. A critical one stays until it is dismissed, unless its sender asked
 *    for a timeout, and shows even while silent
 *  - `isNew`, for what arrived since the control center was last closed
 *  - Clearing with a few seconds to undo it
 *  - The `transient` hint: such a notification is never stored, leaves the list once its popup
 *    or the control center closes, and is dropped outright while silent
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
        // Without the default action, which activate() runs.
        readonly property var buttons: actions.filter(action => action.identifier !== "default" && action.text)
        readonly property bool hasDefaultAction: actions.some(action => action.identifier === "default")
        property bool popup: false
        property bool isNew: false
        property string appIcon: notification?.appIcon ?? ""
        property string appName: notification?.appName ?? ""
        property string desktopEntry: notification?.desktopEntry ?? ""
        property string body: notification?.body ?? ""
        property string image: notification?.image ?? ""
        property string summary: notification?.summary ?? ""
        property double time
        property string urgency: notification?.urgency.toString() ?? "normal"
        readonly property bool critical: urgency === NotificationUrgency.Critical.toString()
        readonly property bool low: urgency === NotificationUrgency.Low.toString()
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
                    root.save();
            }
        }
    }

    // Removes wrappers from the list and destroys them. `dismiss` closes them on the server too,
    // and must be false when the server is what closed them. Returns whether any was still
    // listed; the caller writes the file.
    function forget(dropped: var, dismiss: bool): bool {
        const listedIds = new Set([...root.list, ...root.cleared].map(notif => notif.notificationId));
        dropped = dropped.filter(notif => listedIds.has(notif.notificationId));
        if (dropped.length === 0)
            return false;

        // The list goes first: dismiss() re-enters here through the closed signal, and finds
        // nothing left to drop.
        const droppedIds = new Set(dropped.map(notif => notif.notificationId));
        root.list = root.list.filter(notif => !droppedIds.has(notif.notificationId));
        root.cleared = root.cleared.filter(notif => !droppedIds.has(notif.notificationId));
        for (const notif of dropped) {
            // A popup still fading out goes on showing these after the server deletes the
            // notification they are bound to, so the bindings are replaced by their values.
            for (const name of ["actions", "appIcon", "appName", "body", "desktopEntry", "image", "summary", "urgency"])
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

    // "" when the image is only an icon, whose name unwrapImage gives.
    function pictureSource(image: string): string {
        return View.pictureSource(image, Quickshell.env("HOME"));
    }

    function unwrapImage(image: string): string {
        return View.unwrapImage(image);
    }

    function relativeTime(time: double): string {
        return View.relativeTime(time, Time.date.getTime());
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

    // Cleared notifications stay in the file until undoing is no longer possible, so that a shell
    // that stops in between has not lost them.
    function save(): void {
        notifFileView.setText(root.stringifyList([...root.list, ...root.cleared]));
    }

    // Dismisses what it drops, so that senders hear their notifications are gone. Returns whether
    // anything was dropped; the caller writes the file.
    function prune(): bool {
        const kept = Retention.retain(root.list, Date.now());
        if (kept.length === root.list.length)
            return false;
        const keptIds = new Set(kept.map(notif => notif.notificationId));
        root.forget(root.list.filter(notif => !keptIds.has(notif.notificationId)), true);
        return true;
    }

    onControlCenterOpenChanged: {
        if (controlCenterOpen) {
            for (const notif of root.list)
                notif.popup = false;
            // Pruned here too, because otherwise only a new notification trims the history.
            if (prune())
                root.save();
            return;
        }
        for (const notif of root.list)
            notif.isNew = false;
        root.forget(root.list.filter(notif => notif.isTransient), true);
    }

    // For StatusIcons, which owns the control center.
    signal controlCenterRequested(open: bool)

    property bool silent: false
    property bool controlCenterOpen: false
    property var filePath: `${Quickshell.env("HOME")}/.cache/notifications/notifications.json`
    property list<Notif> list: []
    property var popupList: list.filter(notif => notif.popup)
    readonly property bool hasNew: list.some(notif => notif.isNew)
    property var listArray: list.map(notif => notif)

    readonly property var groupedList: View.group(root.list)
    // Critical groups first, so that a burst of others cannot push one out of sight.
    readonly property var popupGroups: {
        const groups = View.group(root.popupList);
        return [...groups.filter(group => group.critical), ...groups.filter(group => !group.critical)];
    }

    // What clear() took off the list and can still give back.
    property list<Notif> cleared: []
    // The share of the undo time that is left, from 1 to 0.
    property real undoLeft: 0

    NumberAnimation {
        id: undoWindow
        target: root
        property: "undoLeft"
        from: 1
        to: 0
        duration: 5000
        onFinished: root.finishClear()
    }

    // Senders hear about it only when the undo time is over, so that undone notifications keep
    // their actions.
    function clear(notifs: var): void {
        root.finishClear();
        const ids = new Set(notifs.map(notif => notif.notificationId));
        root.cleared = root.list.filter(notif => ids.has(notif.notificationId));
        root.list = root.list.filter(notif => !ids.has(notif.notificationId));
        undoWindow.restart();
    }

    function undoClear(): void {
        undoWindow.stop();
        root.undoLeft = 0;
        root.list = [...root.list, ...root.cleared].sort((a, b) => b.time - a.time);
        root.cleared = [];
    }

    function finishClear(): void {
        undoWindow.stop();
        root.undoLeft = 0;
        if (root.forget([...root.cleared], true))
            root.save();
    }

    Component {
        id: notifComponent
        Notif {}
    }

    // Quickshell's notification ids start at 1 on each run, while saved notifications can already
    // hold higher ones. Adding this offset avoids collisions.
    property int idOffset
    signal initDone
    signal notify(notification: var)
    signal discard(id: int)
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
            const critical = notification.urgency === NotificationUrgency.Critical;
            if (notification.transient && root.silent && !critical) {
                notification.dismiss();
                return;
            }
            notification.tracked = true;
            const newNotifObject = notifComponent.createObject(root, {
                "notificationId": notification.id + root.idOffset,
                "notification": notification,
                "time": Date.now(),
                "isNew": true
            });
            root.list = [newNotifObject, ...root.list];
            root.prune();

            if (!root.controlCenterOpen && (!root.silent || critical)) {
                // The app's notifications share one card, so its earlier ones start over.
                for (const notif of root.popupList) {
                    if (View.groupKey(notif) === View.groupKey(newNotifObject))
                        notif.timeLeft = notif.timeout;
                }
                newNotifObject.popup = true;
                if (notification.expireTimeout > 0)
                    newNotifObject.timeout = notification.expireTimeout;
                else if (notification.expireTimeout < 0 && !critical)
                    newNotifObject.timeout = 5000;
            }

            root.notify(newNotifObject);
            root.save();
        }
    }

    function discardNotification(id) {
        console.log("[Notifications] Discarding notification with ID: " + id);
        if (root.forget(root.list.filter(notif => notif.notificationId === id), true))
            root.save();
    }

    function discardNotifications(notifs: var): void {
        if (root.forget([...notifs], true))
            root.save();
    }

    // Runs the sender's default action. False when there is none, or it no longer works because
    // the notification is from before a restart.
    function activate(notif: var): bool {
        if (!notif.hasDefaultAction)
            return false;
        notif.popup = false;
        root.controlCenterRequested(false);
        root.attemptInvokeAction(notif.notificationId, "default");
        return true;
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
                    "actions": [] // Actions only work while the server tracks the notification.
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
            let maxId = 0;
            root.list.forEach(notif => {
                maxId = Math.max(maxId, notif.notificationId);
            });

            console.log("[Notifications] File loaded");
            root.idOffset = maxId;
            if (root.prune())
                root.save();
            root.initDone();
        }
        onLoadFailed: error => {
            if (error == FileViewError.FileNotFound) {
                console.log("[Notifications] File not found, creating new file.");
                root.list = [];
                root.save();
            } else {
                console.log("[Notifications] Error loading file: " + error);
            }
        }
    }
}
