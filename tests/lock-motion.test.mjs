import assert from "node:assert/strict";
import path from "node:path";
import test from "node:test";

import { blocks, read } from "./qml-source.mjs";

const repoRoot = path.dirname(path.dirname(new URL(import.meta.url).pathname));
const lockDir = path.join(repoRoot, "modules", "lock");
const appearance = read(repoRoot, "modules", "common", "Appearance.qml");
const surface = read(lockDir, "LockSurface.qml");
const profile = read(lockDir, "LockProfile.qml");

function tier(name) {
    const [declaration] = blocks(appearance, `readonly property QtObject ${name}: QtObject`);
    assert.ok(declaration, `Appearance.animation.${name} is not declared`);
    return declaration;
}

function duration(token, name = "duration") {
    const declaration = token.match(new RegExp(`readonly property int ${name}: (\\d+)`));
    assert.ok(declaration, `the token declares no ${name}`);
    return Number(declaration[1]);
}

function curve(token) {
    const declaration = token.match(/readonly property var bezierCurve: \[([^\]]*)\]/);
    assert.ok(declaration, "the token declares no bezierCurve");
    return declaration[1].split(",").map(Number);
}

// The innermost `Item { … }` around a needle, so tests do not depend on nesting depth.
function enclosingItem(source, needle) {
    const containing = blocks(source, "Item").filter(block => block.includes(needle));
    assert.ok(containing.length, `nothing encloses ${needle}`);
    return containing.reduce((smallest, block) => block.length < smallest.length ? block : smallest);
}

// A composition settling at the same rate as the prompt arriving reads as one slab.
test("travel and appear are separate Appearance tokens", () => {
    assert.equal(duration(tier("compositionTravel")), 380);
    assert.equal(duration(tier("compositionAppear")), 180);
    assert.equal(duration(tier("compositionAppear"), "riseDuration"), 240);
});

test("the appear tier is quicker than the composition it arrives over", () => {
    const travel = duration(tier("compositionTravel"));

    assert.ok(duration(tier("compositionAppear")) < travel);
    assert.ok(duration(tier("compositionAppear"), "riseDuration") < travel);
});

// M3 emphasized puts its first control point at y=0, so a travelling element would hesitate
// before it moves.
test("the travel curve leaves immediately", () => {
    assert.deepEqual(curve(tier("compositionTravel")), [0.2, 0.8, 0.2, 1.0, 1, 1]);
});

// Qt requires the last point of a bezierCurve to be (1, 1). It rejects a four-number curve
// outright, and the easing silently falls back to linear.
test("both tiers spell out a complete cubic bezier", () => {
    for (const name of ["compositionTravel", "compositionAppear"]) {
        const points = curve(tier(name));

        assert.equal(points.length, 6, `${name} is not a complete curve`);
        assert.deepEqual(points.slice(-2), [1, 1], `${name} does not end at (1, 1)`);
    }
});

test("the clock and the profile travel on the travel token", () => {
    for (const element of ["LockClock", "LockProfile"]) {
        const [block] = blocks(surface, element);

        assert.match(block, /Appearance\.animation\.compositionTravel\.duration/);
        assert.match(block, /Appearance\.animation\.compositionTravel\.bezierCurve/);
    }
});

test("no part of the reveal is left on the single slow speed", () => {
    assert.doesNotMatch(surface, /elementMoveSlow/);
    assert.doesNotMatch(profile, /elementMoveSlow/);
});

test("the prompt and the fingerprint chip appear as one element", () => {
    const authLayer = enclosingItem(surface, "LockAuthArea {");

    assert.ok(authLayer.includes("LockFingerprint {"));
    // The clock and the profile travel while these two fade, and one element cannot do both.
    assert.ok(!authLayer.includes("LockClock"));
});

test("the appearing elements fade and rise together on the appear token", () => {
    const appearing = [enclosingItem(surface, "LockAuthArea {"), blocks(surface, "LockPowerControls")[0]];

    for (const block of appearing) {
        assert.match(block, /opacity: root\.revealed \? 1 : 0/);
        assert.match(block, /Appearance\.animation\.compositionAppear\.duration/);

        // A transform, because the layout owns `y`: animating `y` would play a message growing
        // the prompt as a reveal.
        assert.match(block, /transform: Translate/);
        assert.match(block, /Appearance\.sizes\.lockRevealRise/);
        assert.match(block, /Appearance\.animation\.compositionAppear\.riseDuration/);
    }
});

test("the rise distance is a token rather than a literal", () => {
    assert.match(appearance, /readonly property real lockRevealRise: 14\b/);
});

// The surface is constructed when the lock is raised, so construction is the entrance.
test("raising the lock animates the content in", () => {
    assert.match(surface, /property real entranceScale: 0\.9\b/);
    assert.match(surface, /property real entranceOpacity: 0\b/);

    const [completed] = blocks(surface, "Component.onCompleted:");
    assert.ok(completed, "nothing starts the entrance");
    assert.match(completed, /entranceScale = 1\b/);
    assert.match(completed, /entranceOpacity = 1\b/);
});

// Fading or scaling the background with the content would show the unlocked session through it
// for as long as the entrance ran.
test("the entrance animates the content over an untouched background", () => {
    const content = enclosingItem(surface, "opacity: root.entranceOpacity");

    assert.match(content, /scale: root\.entranceScale\b/);
    assert.ok(content.includes("LockClock {"));
    assert.ok(!content.includes("LockBackground"));

    const [background] = blocks(surface, "LockBackground");
    assert.doesNotMatch(background, /entrance|opacity|scale/);
});
