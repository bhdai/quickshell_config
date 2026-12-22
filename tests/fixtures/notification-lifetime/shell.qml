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
    property var firstDelegate: null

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

        ListView {
            id: popups
            width: 400
            height: 1200
            model: ScriptModel {
                values: Notifications.popupList
            }
            delegate: NotificationPopup {
                required property var modelData
                notif: modelData
                width: 400
            }
            remove: Transition {
                NumberAnimation {
                    property: "opacity"
                    to: 0
                    duration: 250
                }
            }
        }

        NotificationList {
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
                root.firstDelegate = popups.itemAtIndex(0);
                root.wrapper("first").setPaused(true);
                root.send([`<img src="${root.imageUrl}/summary">second`, `<im<img>g src="${root.imageUrl}/nested">`]);
                root.send(["third", `<IMG\nSRC="${root.imageUrl}/newline">`]);
                break;
            case 2:
                root.report("all-received", Notifications.list.length === 3);
                root.report("popup-delegate-survives", root.firstDelegate !== null && [0, 1, 2].some(i => popups.itemAtIndex(i) === root.firstDelegate));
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
                Notifications.hideNotificationPopup(paused.notificationId);
                root.send(["fourth"]);
                root.send(["-e", "transient"]);
                break;
            case 5:
                root.report("closing-a-hovered-popup-unpauses", !root.wrapper("second").internalTimer.isPaused);
                Notifications.timeoutNotification(root.wrapper("transient").notificationId);
                root.report("transient-leaves", Notifications.list.length === 2);
                Notifications.discardAllNotifications();
                root.send(["grouped"]);
                break;
            case 6:
                Notifications.discardGroup("notify-send");
                root.report("discard-group", Notifications.list.length === 0);
                break;
            case 9:
                root.report("wrappers-destroyed", root.destroyed === 6);
                Qt.quit();
                break;
            }
        }
    }
}
