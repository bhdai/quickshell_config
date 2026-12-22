/**
 * Arc geometry for the occupancy gauge, in degrees clockwise from three o'clock as
 * `PathAngleArc` expects. The opening is at the bottom.
 */

.pragma library

const START_ANGLE = 135;
const SWEEP = 270;

// Pixels between the active arc and the track, matching `StyledProgressBar`. It is a distance
// rather than an angle so that it does not widen on a larger gauge.
const TRACK_GAP = 4;

/**
 * `fraction` is 0 to 1; anything that is not a finite number draws an empty gauge. `radius` is
 * that of the arc's centre line. Round caps extend each arc by half of `strokeWidth`, so the
 * angular gap has to include a whole stroke.
 */
function occupancyArcs(fraction, radius, strokeWidth) {
    const occupancy = typeof fraction === "number" && Number.isFinite(fraction)
        ? Math.min(Math.max(fraction, 0), 1)
        : 0;

    const gapDegrees = radius > 0 ? (TRACK_GAP + strokeWidth) / radius * 180 / Math.PI : 0;
    const activeSweep = SWEEP * occupancy;
    const trackStartAngle = START_ANGLE + activeSweep + gapDegrees;
    const trackSweep = Math.max(START_ANGLE + SWEEP - trackStartAngle, 0);

    return {
        activeSweep: activeSweep,
        trackStartAngle: trackStartAngle,
        trackSweep: trackSweep,
        // Once the track has run out there is no room for the dot beside the arc.
        stopVisible: trackSweep > 0
    };
}
