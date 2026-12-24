import assert from "node:assert/strict";
import test from "node:test";

import { loadQmlJs } from "./load-qml-js.mjs";

const { parseStopThreshold, formatDuration, secondsToTarget } = loadQmlJs(
    new URL("../services/charge_limit.js", import.meta.url),
    ["parseStopThreshold", "formatDuration", "secondsToTarget"],
);

test("the last assignment for the battery wins", () => {
    const config = "STOP_CHARGE_THRESH_BAT0=80\nSTOP_CHARGE_THRESH_BAT1=60\nSTOP_CHARGE_THRESH_BAT0=\"70\"\n";
    assert.equal(parseStopThreshold(config, "BAT0"), 70);
    assert.equal(parseStopThreshold(config, "BAT1"), 60);
});

test("a commented-out, missing or full threshold is no limit", () => {
    assert.equal(parseStopThreshold("#STOP_CHARGE_THRESH_BAT0=80\n", "BAT0"), 0);
    assert.equal(parseStopThreshold("START_CHARGE_THRESH_BAT0=65\n", "BAT0"), 0);
    assert.equal(parseStopThreshold("STOP_CHARGE_THRESH_BAT0=100\n", "BAT0"), 0);
});

test("durations carry rounded minutes into the hour", () => {
    assert.equal(formatDuration(17 * 60), "17m");
    assert.equal(formatDuration(59.7 * 60), "1h 0m");
    assert.equal(formatDuration(3 * 3600 + 13 * 60), "3h 13m");
});

test("the estimate is for the given target, and absent when there is none to make", () => {
    assert.equal(Math.round(secondsToTarget(0.5, 0.7, 50, 20)), 1800);
    assert.equal(secondsToTarget(0.7, 0.7, 50, 20), 0);
    assert.equal(secondsToTarget(0.5, 1, 50, 0), 0);
});
