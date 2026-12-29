import assert from "node:assert/strict";
import test from "node:test";

import { loadQmlJs } from "./load-qml-js.mjs";

const { arrange } = loadQmlJs(
    new URL("../modules/bar/SysTrayLayout.js", import.meta.url),
    ["arrange"],
);

test("a tray that fits stays on one row", () => {
    assert.equal(arrange(0, 1, 6).wrapped, false);
    assert.equal(arrange(0, 6, 6).wrapped, false);
    assert.equal(arrange(2, 4, 6).wrapped, false);
});

test("a longer tray wraps, counting the edit button as a cell", () => {
    assert.deepEqual(arrange(0, 7, 6), { wrapped: true, columns: 4 });
    assert.deepEqual(arrange(0, 9, 6), { wrapped: true, columns: 5 });
    assert.deepEqual(arrange(0, 11, 6), { wrapped: true, columns: 6 });
    assert.deepEqual(arrange(0, 12, 6), { wrapped: true, columns: 5 });
});

test("pinned apps count towards wrapping and can set the width", () => {
    assert.deepEqual(arrange(1, 6, 6), { wrapped: true, columns: 4 });
    assert.deepEqual(arrange(6, 1, 6), { wrapped: true, columns: 6 });
    assert.deepEqual(arrange(7, 0, 6), { wrapped: true, columns: 4 });
});

test("no row is ever longer than the maximum", () => {
    for (let pinned = 0; pinned <= 20; ++pinned) {
        for (let hidden = 0; hidden <= 20; ++hidden)
            assert.ok(arrange(pinned, hidden, 6).columns <= 6);
    }
});
