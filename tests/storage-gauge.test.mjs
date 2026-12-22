import assert from "node:assert/strict";
import path from "node:path";
import test from "node:test";

import { loadQmlJs } from "./load-qml-js.mjs";

const repoRoot = path.dirname(path.dirname(new URL(import.meta.url).pathname));
const gauge = loadQmlJs(path.join(repoRoot, "modules", "dashboard", "storage_gauge.js"), ["START_ANGLE", "SWEEP", "TRACK_GAP", "occupancyArcs"]);

// Pixel distances recovered from angles carry a rounding error.
function near(actual, expected, message) {
    assert.ok(Math.abs(actual - expected) < 1e-6, `${message ?? "value"}: ${actual} is not ${expected}`);
}

// Qt measures arcs clockwise from three o'clock, so 135° is the bottom left and a 270° sweep
// ends at the bottom right.
test("the gauge is 270° with its opening centred at the bottom", () => {
    assert.equal(gauge.START_ANGLE, 135);
    assert.equal(gauge.SWEEP, 270);
    assert.equal(gauge.START_ANGLE + gauge.SWEEP, 405);
});

test("occupancy is the fraction of the sweep the active arc covers", () => {
    assert.equal(gauge.occupancyArcs(0, 58, 8).activeSweep, 0);
    assert.equal(gauge.occupancyArcs(0.5, 58, 8).activeSweep, 135);
    assert.equal(gauge.occupancyArcs(1, 58, 8).activeSweep, 270);
});

// Material 3 breaks the track where the active indicator ends.
test("the track resumes past a gap and ends where a full filesystem would", () => {
    const { activeSweep, trackStartAngle, trackSweep } = gauge.occupancyArcs(0.5, 58, 8);
    const separation = (trackStartAngle - gauge.START_ANGLE - activeSweep) / 180 * Math.PI * 58;

    near(separation, gauge.TRACK_GAP + 8, "the break the reader sees");
    assert.equal(trackStartAngle + trackSweep, gauge.START_ANGLE + gauge.SWEEP);
});

// A round cap paints half a stroke past each arc's end, so separating the angles by the gap
// alone would let a thick stroke cover it.
test("the gap is left showing after both round caps have taken their half stroke", () => {
    const thin = gauge.occupancyArcs(0.5, 58, 4);
    const thick = gauge.occupancyArcs(0.5, 58, 16);
    const painted = arcs => (arcs.trackStartAngle - gauge.START_ANGLE - arcs.activeSweep) / 180 * Math.PI * 58;

    near(painted(thin) - 4, gauge.TRACK_GAP, "a thin stroke's break");
    near(painted(thick) - 16, gauge.TRACK_GAP, "a thick stroke's break");
});

// The gap is a distance on the ring, not an angle.
test("a wider gauge spends fewer degrees on the same gap", () => {
    const small = gauge.occupancyArcs(0.5, 40, 8);
    const large = gauge.occupancyArcs(0.5, 80, 8);

    assert.ok(small.trackStartAngle > large.trackStartAngle);
    near(small.trackStartAngle - gauge.START_ANGLE - small.activeSweep,
        2 * (large.trackStartAngle - gauge.START_ANGLE - large.activeSweep), "the gap in degrees");
});

// The dot marks where a full filesystem would end, so there is nothing to mark once the arc
// reaches it.
test("a full filesystem leaves no track and no stop to mark", () => {
    const full = gauge.occupancyArcs(1, 58, 8);

    assert.equal(full.trackSweep, 0);
    assert.equal(full.stopVisible, false);
    assert.equal(gauge.occupancyArcs(0.5, 58, 8).stopVisible, true);
});

// An arc drawn past its own end would show the disk as over-full.
test("occupancy at the very top of the scale stays inside the sweep", () => {
    const nearlyFull = gauge.occupancyArcs(0.995, 58, 8);

    assert.ok(nearlyFull.activeSweep < gauge.SWEEP);
    assert.equal(nearlyFull.trackSweep, 0);
    assert.ok(nearlyFull.trackStartAngle > gauge.START_ANGLE + gauge.SWEEP);
});

// The gauge has to be drawn before the first `df` returns, and empty is the one position that
// is not mistaken for a measurement.
test("an unavailable or impossible occupancy draws as empty", () => {
    for (const fraction of [null, undefined, NaN, -0.2, "20%"])
        assert.equal(gauge.occupancyArcs(fraction, 58, 8).activeSweep, 0);

    assert.equal(gauge.occupancyArcs(1.4, 58, 8).activeSweep, 270);
});
