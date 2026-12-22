import assert from "node:assert/strict";
import path from "node:path";
import test from "node:test";

import { loadQmlJs } from "./load-qml-js.mjs";

const repoRoot = path.dirname(path.dirname(new URL(import.meta.url).pathname));
const ceiling = loadQmlJs(path.join(repoRoot, "modules", "dashboard", "network_ceiling.js"), [
    "FLOOR_BYTES_PER_SECOND",
    "peakRate",
    "ceilingTarget",
    "settleCeiling"
]);

const { FLOOR_BYTES_PER_SECOND, peakRate, ceilingTarget, settleCeiling } = ceiling;

test("a direction's peak is the largest reading in its window", () => {
    assert.equal(peakRate([1200, 90000, 4]), 90000);
    assert.equal(peakRate([0, 0, 0]), 0);
});

// A direction that is rebaselining puts NaN in its row. A window with only gaps has no peak,
// which is not a peak of zero.
test("a missing reading is not a peak, and no readings is no peak", () => {
    assert.equal(peakRate([NaN, 4096, NaN]), 4096);
    assert.equal(peakRate([NaN, NaN]), null);
    assert.equal(peakRate([]), null);
});

// Without a floor, an idle minute would divide by zero or draw noise at full scale.
test("an idle network scales to the floor rather than to its own zero", () => {
    assert.equal(FLOOR_BYTES_PER_SECOND, 1024);
    assert.equal(ceilingTarget(null, null), 1024);
    assert.equal(ceilingTarget(0, 0), 1024);
    assert.equal(ceilingTarget(12, 7), 1024);
});

// On separate scales an upload at a tenth of the download would draw at the same height.
test("the ceiling is the peak of both directions together", () => {
    assert.equal(ceilingTarget(20000, 3000), 20000);
    assert.equal(ceilingTarget(5000, 90000), 90000);
    assert.equal(ceilingTarget(null, 90000), 90000);
});

// A line above the ceiling is clamped to it, so a lagging rise would flatten the top off the
// spike.
test("the ceiling rises to a burst immediately", () => {
    assert.equal(settleCeiling(1024, 500000), 500000);
    assert.equal(settleCeiling(NaN, 8192), 8192);
});

// Dropping the ceiling in one step when a peak leaves the window would lift the whole line,
// which looks like traffic that did not happen.
test("the ceiling falls by half its excess a sample, and settles", () => {
    assert.equal(settleCeiling(500000, 100000), 300000);
    assert.equal(settleCeiling(300000, 100000), 200000);

    // Close enough to snap: another halving would not be visible but would keep changing the
    // ceiling label.
    assert.equal(settleCeiling(100500, 100000), 100000);
});

test("the settled ceiling never goes under the floor", () => {
    assert.equal(settleCeiling(2048, 1024), 1536);
    assert.equal(settleCeiling(1024, 1024), 1024);
});
