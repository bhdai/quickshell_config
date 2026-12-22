import assert from "node:assert/strict";
import { readdirSync } from "node:fs";
import path from "node:path";
import test from "node:test";

import { blocks, read } from "./qml-source.mjs";

const repoRoot = path.dirname(path.dirname(new URL(import.meta.url).pathname));
const lockDir = path.join(repoRoot, "modules", "lock");
const appearance = read(repoRoot, "modules", "common", "Appearance.qml");
const clock = read(lockDir, "LockClock.qml");

function sizeToken(name) {
    const declaration = appearance.match(new RegExp(`readonly property real ${name}: ([\\d.]+)`));
    assert.ok(declaration, `Appearance.sizes.${name} is not declared`);
    return Number(declaration[1]);
}

// Tuned on hardware: a 300px ceiling for the time took about a quarter of a 1200px-tall panel's
// height.
test("the clock's type metrics are the tuned display sizes", () => {
    assert.equal(sizeToken("lockClockMin"), 120);
    assert.equal(sizeToken("lockClockMax"), 240);
    assert.equal(sizeToken("lockClockDateMin"), 18);
    assert.equal(sizeToken("lockClockDateMax"), 28);
    assert.equal(sizeToken("lockClockGap"), 21);
});

// The fraction puts a 1920 output past the ceiling, so narrower outputs still scale instead of
// every display getting the same constant.
test("the clock is sized from the output between those bounds", () => {
    assert.match(clock, /property real availableWidth/);
    assert.match(clock, /readonly property real timeFraction: 0\.145\b/);
    assert.match(clock, /readonly property real dateFraction: 0\.016\b/);
    assert.match(clock, /timeSize: Math\.max\(Appearance\.sizes\.lockClockMin, Math\.min\(root\.availableWidth \* root\.timeFraction, Appearance\.sizes\.lockClockMax\)\)/);
    assert.match(clock, /dateSize: Math\.max\(Appearance\.sizes\.lockClockDateMin, Math\.min\(root\.availableWidth \* root\.dateFraction, Appearance\.sizes\.lockClockDateMax\)\)/);
});

test("the clock takes its size, date size and gap from those", () => {
    const [time, date] = blocks(clock, "Text");

    assert.match(time, /font\.pixelSize: root\.timeSize\b/);
    assert.match(date, /font\.pixelSize: root\.dateSize\b/);
    assert.match(clock, /spacing: Appearance\.sizes\.lockClockGap\b/);
});

// Only the surface knows how wide the output is. A clock left at its default width would fall
// to the lower bound on every screen.
test("the surface hands the clock the width it is composed on", () => {
    const [instantiation] = blocks(read(lockDir, "LockSurface.qml"), "LockClock");

    assert.match(instantiation, /availableWidth: parent\.width\b/);
});

// At display size the time needs negative tracking to read as one shape, and tight leading to
// keep the date close. The tracking is tuned for this weight: a Light face's tracking would
// close the counters of a heavier one.
test("the time carries its tracking and leading", () => {
    const [time] = blocks(clock, "Text");

    assert.match(time, /font\.weight: Font\.Normal\b/);
    assert.match(time, /font\.letterSpacing: -0\.07 \* root\.timeSize\b/);
    assert.match(time, /lineHeight: 0\.86\b/);
});

// A distance field is cached at one base size and scaled, which looks like a blown-up bitmap at
// display size and again under the reveal's `scale`.
test("the time is drawn from curves rather than from a scaled distance field", () => {
    const [time] = blocks(clock, "Text");

    assert.match(time, /renderType: Text\.CurveRendering\b/);
});

// In a proportional font each digit has its own advance, so a centred clock would shift every
// minute.
test("the digits are tabular, so the centred clock holds still", () => {
    const [time] = blocks(clock, "Text");

    assert.match(time, /font\.features: \(\{[\s\S]*"tnum": 1/);
});

test("no lock file sets a font size or a spacing as a literal", () => {
    const offenders = [];

    for (const name of readdirSync(lockDir).filter(entry => entry.endsWith(".qml"))) {
        read(lockDir, name).split("\n").forEach((line, index) => {
            if (/(?:font\.pixelSize|spacing):\s*[\d.]+\s*$/.test(line))
                offenders.push(`${name}:${index + 1}`);
        });
    }

    assert.deepEqual(offenders, []);
});
