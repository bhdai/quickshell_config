import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.controlCenter.notifications
import qs.modules.notificationPopup
import qs.services

/**
 * Drives the real notification server over a private session bus: a malformed history file,
 * bodies that try to load an image, and every way a notification leaves the list.
 */
ShellRoot {
    id: root

    property var wrappers: []
    property int destroyed: 0

    function report(name: string, ok: bool): void {
        console.log(`CHECK ${name} ${ok ? "ok" : "FAILED"}`);
    }

    function send(args: var): void {
        Quickshell.execDetached(["notify-send", "-t", "60000", ...args]);
    }

    function wrapper(summary: string): var {
        return Notifications.list.find(notif => notif.summary.endsWith(summary)) ?? null;
    }

    Connections {
        target: Notifications
        function onNotify(notif: var): void {
            notif.Component.destruction.connect(() => root.destroyed++);
        }
    }

    // Popups itself is a layer surface, which the offscreen platform cannot create.
    FloatingWindow {
        implicitWidth: 400
        implicitHeight: 1200
        visible: true

        PopupCards {
            id: popups
            width: 400
        }

        NotificationPanel {
            y: 600
            width: 400
        }
    }

    property int step: 0
    readonly property string imageUrl: `http://127.0.0.1:${Quickshell.env("IMAGE_PORT")}`

    Timer {
        interval: 500
        repeat: true
        running: true
        onTriggered: {
            switch (root.step++) {
            case 0:
                root.report("malformed-history-starts-empty", Notifications.list.length === 0);
                root.send(["first", `<img src="${root.imageUrl}/plain">text`]);
                break;
            case 1:
                root.wrapper("first").setPaused(true);
                root.send([`<img src="${root.imageUrl}/summary">second`, `<im<img>g src="${root.imageUrl}/nested">`]);
                root.send(["third", `<IMG\nSRC="${root.imageUrl}/newline">`]);
                break;
            case 2:
                root.report("all-received", Notifications.list.length === 3);
                root.report("one-card-per-app", popups.cards.length === 1 && popups.cards[0].group.count === 3);
                Notifications.attemptInvokeAction(root.wrapper("first").notificationId, "gone");
                Notifications.discardNotification(root.wrapper("first").notificationId);
                break;
            case 3:
                root.report("discard-one", Notifications.list.length === 2);
                Quickshell.execDetached(["gdbus", "call", "--session", "--dest", "org.freedesktop.Notifications", "--object-path", "/org/freedesktop/Notifications", "--method", "org.freedesktop.Notifications.CloseNotification", `${root.wrapper("third").notification.id}`]);
                break;
            case 4:
                root.report("closed-by-sender", Notifications.list.length === 1);
                const paused = root.wrapper("second");
                paused.setPaused(true);
                paused.popup = false;
                paused.setPaused(false);
                root.send(["fourth"]);
                root.send(["-e", "transient"]);
                break;
            case 5:
                root.report("fourth-is-new", Notifications.hasNew);
                Notifications.timeoutNotification(root.wrapper("transient").notificationId);
                root.report("transient-leaves", Notifications.list.length === 2);
                Notifications.clear([...Notifications.list]);
                root.report("clear-keeps-notifications-alive", Notifications.list.length === 0 && Notifications.cleared.every(notif => notif.notification !== null));
                Notifications.undoClear();
                root.report("undo-restores", Notifications.list.length === 2 && Notifications.cleared.length === 0);
                Notifications.clear([...Notifications.list]);
                Notifications.finishClear();
                Notifications.silent = true;
                root.send(["-u", "normal", "quiet"]);
                root.send(["-u", "critical", "-t", "-1", "urgent"]);
                break;
            case 6:
                root.report("only-critical-breaks-silence", !root.wrapper("quiet").popup && root.wrapper("urgent").popup && root.wrapper("urgent").timeout === -1);
                Notifications.discardNotifications([...Notifications.list]);
                root.report("discard-many", Notifications.list.length === 0);
                break;
            case 9:
                root.report("wrappers-destroyed", root.destroyed === 7);
                Qt.quit();
                break;
            }
        }
    }
}
