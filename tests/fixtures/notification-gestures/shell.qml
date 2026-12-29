import QtQuick
import QtTest
import Quickshell
import qs.modules.controlCenter.notifications
import qs.modules.notificationPopup
import qs.services

/**
 * Four mails and one chat message go through the panel, then through the popups. TestCase is here
 * for its synthetic pointer; it does not start by itself outside qmltestrunner.
 */
ShellRoot {
    id: root

    function report(name: string, ok: bool): void {
        console.log(`CHECK ${name} ${ok ? "ok" : `FAILED (${counts()}, panel ${panel.implicitHeight}, cards ${popups.cards.length})`}`);
    }

    function counts(): string {
        return Notifications.groupedList.map(group => `${group.key}:${group.count}`).sort().join(" ");
    }

    function send(app: string, summary: string): void {
        Quickshell.execDetached(["notify-send", "-a", app, "-t", "1500", summary, "A body that is long enough to wrap onto a second line of the card, and then onto a third one."]);
    }

    FloatingWindow {
        implicitWidth: 900
        implicitHeight: 900
        visible: true

        NotificationPanel {
            id: panel
            width: 410
            height: implicitHeight
            maxPanelHeight: 330
        }

        PopupCards {
            id: popups
            x: 450
            width: 390
        }
    }

    TestCase {
        id: pointer
        when: false

        function drag(item: Item, y: real, distance: real): void {
            mousePress(item, 200, y);
            for (let i = 1; i <= 12; i++)
                mouseMove(item, 200 + distance * i / 12, y, 16);
            // Long enough that letting go is not a fling.
            wait(120);
            mouseRelease(item, 200 + distance, y);
            wait(900);
        }

        function run(): void {
            Notifications.controlCenterOpen = true;
            for (const summary of ["one", "two", "three", "four"]) {
                root.send("mail", summary);
                wait(120);
            }
            root.send("chat", "hello");
            wait(700);
            root.report("no-popup-while-open", root.counts() === "chat:1 mail:4" && Notifications.popupList.length === 0);

            drag(panel, 80, 60);
            root.report("short-drag-springs-back", root.counts() === "chat:1 mail:4");
            drag(panel, 80, 220);
            root.report("long-drag-dismisses", root.counts() === "mail:4");

            const collapsed = panel.implicitHeight;
            mouseClick(panel, 150, 130);
            wait(800);
            root.report("group-opens", panel.implicitHeight > collapsed);
            drag(panel, 150, -220);
            root.report("one-row-swipes-left", root.counts() === "mail:3");
            mouseWheel(panel, 200, 200, 0, -240);
            wait(500);
            root.report("vertical-wheel-does-not-swipe", root.counts() === "mail:3");

            mouseClick(panel, 350, 29);
            wait(900);
            root.report("clears", Notifications.list.length === 0 && Notifications.cleared.length === 3);
            mouseClick(panel, 365, 29);
            wait(700);
            root.report("undoes", root.counts() === "mail:3");
            mouseWheel(panel, 200, 80, 600, 0);
            wait(1000);
            root.report("horizontal-wheel-dismisses", root.counts() === "");

            Notifications.controlCenterOpen = false;
            for (const app of ["a", "b", "c", "d"])
                root.send(app, app);
            wait(900);
            root.report("popups-are-limited", popups.cards.filter(card => !card.leaving).length === 3 && popups.hiddenCount === 1);
            const swiped = popups.cards[0].key;
            drag(popups, 40, 220);
            root.report("popup-swipe-dismisses", !Notifications.groupedList.some(group => group.key === swiped));
            mouseMove(popups, 200, 850);
            wait(2600);
            root.report("popups-time-out", popups.cards.length === 0 && Notifications.list.length === 3);
            root.report("finished", true);
            Qt.quit();
        }
    }

    Timer {
        interval: 500
        running: true
        onTriggered: pointer.run()
    }
}
