/**
 * The vertical scale shared by the two network series. The link's capacity cannot be measured
 * here, so the scale comes from the traffic itself. A rescale looks the same as a change in
 * traffic, so the scale is labelled on the plot and falls gradually.
 */

.pragma library

// An idle minute peaks at zero, which is not a usable scale.
const FLOOR_BYTES_PER_SECOND = 1024;

// The share of the distance to a lower target that the ceiling drops per sample.
const FALL_FRACTION = 0.5;

// Within this fraction of the target the ceiling snaps to it, so that the label stops changing.
const SETTLE_FRACTION = 0.01;

// Null if the window holds no reading. Non-finite values are gaps, and reporting zero for them
// would claim a silent minute.
function peakRate(values) {
    let peak = null;
    for (const value of values)
        if (Number.isFinite(value) && (peak === null || value > peak))
            peak = value;
    return peak;
}

function ceilingTarget(downloadPeak, uploadPeak) {
    let target = FLOOR_BYTES_PER_SECOND;
    for (const peak of [downloadPeak, uploadPeak])
        if (Number.isFinite(peak) && peak > target)
            target = peak;
    return target;
}

// Rises at once, because a reading above the ceiling is drawn clamped and would lose the top of
// its spike. Falls gradually, because dropping in one step when a peak leaves the window would
// make every line jump.
function settleCeiling(previous, target) {
    if (!Number.isFinite(previous) || target >= previous)
        return target;

    const next = target + (previous - target) * FALL_FRACTION;
    return next - target <= target * SETTLE_FRACTION ? target : next;
}
