import assert from "node:assert/strict";
import test from "node:test";

import { loadQmlJs } from "./load-qml-js.mjs";

const { group, arrange, mergeCards, relativeTime, pictureSource } = loadQmlJs(
    new URL("../services/notification_view.js", import.meta.url),
    ["group", "arrange", "mergeCards", "relativeTime", "pictureSource"],
);

const notif = (app, time, extra = {}) => ({ desktopEntry: "", appName: app, time, ...extra });
const keys = entries => entries.map(entry => entry.key);

test("notifications group by desktop entry, then by app name, ignoring case", () => {
    const groups = group([
        notif("Mail", 3, { desktopEntry: "org.Mail" }),
        notif("Other name", 2, { desktopEntry: "org.mail" }),
        notif("Chat", 1),
    ]);
    assert.deepEqual(keys(groups), ["org.mail", "chat"]);
    assert.equal(groups[0].count, 2);
    assert.equal(groups[0].latestNotification.time, 3);
});

test("one new or critical notification marks its whole group", () => {
    const [mail] = group([notif("mail", 2), notif("mail", 1, { isNew: true, critical: true })]);
    assert.equal(mail.isNew, true);
    assert.equal(mail.critical, true);
});

test("groups with anything new come before earlier ones, latest first", () => {
    const { fresh, earlier } = arrange(group([
        notif("a", 1), notif("b", 4), notif("c", 2, { isNew: true }), notif("d", 3, { isNew: true }),
    ]), {});
    assert.deepEqual(keys(fresh), ["d", "c"]);
    assert.deepEqual(keys(earlier), ["b", "a"]);
});

test("a group keeps its place when its newest notification is dismissed", () => {
    const memory = {};
    const old = notif("mail", 1);
    const chat = notif("chat", 5, { isNew: true });
    arrange(group([notif("mail", 9, { isNew: true }), chat, old]), memory);
    assert.deepEqual(keys(arrange(group([chat, old]), memory).fresh), ["mail", "chat"]);
});

test("a group that emptied and came back starts over", () => {
    const memory = {};
    arrange(group([notif("mail", 9, { isNew: true })]), memory);
    arrange([], memory);
    assert.deepEqual(keys(arrange(group([notif("mail", 1)]), memory).earlier), ["mail"]);
});

test("a departed card stays beside its old neighbour, marked as leaving", () => {
    const [a, b, c] = group([notif("a", 3), notif("b", 2), notif("c", 1)]);
    const cards = mergeCards([], [a, b, c]);
    const merged = mergeCards(cards, [a, c]);
    assert.deepEqual(merged.map(card => [card.key, card.leaving]), [["a", false], ["b", true], ["c", false]]);
    assert.deepEqual(keys(mergeCards(cards, [])), ["a", "b", "c"]);
});

test("a leaving card is kept when its group comes back", () => {
    const [a] = group([notif("a", 1)]);
    const leaving = mergeCards(mergeCards([], [a]), []);
    assert.deepEqual(mergeCards(leaving, [a]).map(card => card.leaving), [false]);
});

test("times are short, and a clock behind the notification reads as now", () => {
    const now = 1_800_000_000_000;
    assert.equal(relativeTime(now + 30_000, now), "now");
    assert.equal(relativeTime(now - 59_000, now), "now");
    assert.equal(relativeTime(now - 59 * 60_000, now), "59m");
    assert.equal(relativeTime(now - 23.5 * 3_600_000, now), "23h");
});

test("only pictures have a picture source", () => {
    assert.equal(pictureSource("", "/home/u"), "");
    assert.equal(pictureSource("firefox", "/home/u"), "");
    assert.equal(pictureSource("image://icon/firefox", "/home/u"), "");
    assert.equal(pictureSource("/usr/share/icons/a/b.svg", "/home/u"), "");
    assert.equal(pictureSource("image://qsimage/5/1", "/home/u"), "image://qsimage/5/1");
    assert.equal(pictureSource("image://icon//tmp/shot.png", "/home/u"), "file:///tmp/shot.png");
    assert.equal(pictureSource("~/shot.png", "/home/u"), "file:///home/u/shot.png");
    assert.equal(pictureSource("file:///tmp/shot.png", "/home/u"), "file:///tmp/shot.png");
});
