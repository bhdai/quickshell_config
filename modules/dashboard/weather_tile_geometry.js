/**
 * Point lists for the humidity tile's waterline and the sun tile's landscape, in a box measured
 * from its top-left corner. Points are not clamped to the box, so the caller has to clip.
 */

.pragma library

// The wave follows Material 3's wavy progress indicator. It is specified as a count rather than
// a wavelength so that it closes at both edges of a tile of any width.
//
// WAVE_COUNT must stay a half-integer, which mirrors the wave about the tile's centre. With a
// whole number, a crest near one edge faces a trough near the other and the water looks tilted.
// WAVE_PHASE puts both edges on the waterline itself, and is constant because motion would
// suggest a job in progress.
const WAVE_COUNT = 3.5;
const WAVE_AMPLITUDE = 3.5;
const WAVE_PHASE = Math.PI;
const WAVE_SAMPLES = 60;

function waveWavelength(width) {
    return width / WAVE_COUNT;
}

// Fractions of the tile's height. The ridge is a bell rather than the half sine of real solar
// elevation, because at this size a sine looks like a graph rather than terrain.
//
// SUN_PEAK is the crest's height above the horizon and SUN_BASE the depth its tails fall below
// it. The crest has to clear the tile's header, and the horizon has to stay above the two clock
// times. SUN_BASE is deeper than SUN_PEAK so that the ridge is still visibly descending behind
// the translucent ground.
const SUN_HORIZON = 0.53;
const SUN_PEAK = 0.2;
const SUN_BASE = 0.34;
const SUN_SAMPLES = 40;

// The share of the tile's width between sunrise and sunset; the rest is night.
const SUN_DAY_SPAN = 0.75;

// Derived, not tunable: this width makes the ridge cross the horizon exactly at sunrise and
// sunset. Raising SUN_PEAK or SUN_BASE makes the flanks steeper.
const SUN_SPREAD = Math.sqrt(-(SUN_DAY_SPAN / 2) * (SUN_DAY_SPAN / 2) / (2 * Math.log(SUN_BASE / (SUN_PEAK + SUN_BASE))));

// The visible width of the gap around the sun. The stroke is twice this, and its inner half is
// covered by the disc.
const SUN_MARKER_RING = 1.5;

// Approximates Material 3's Sunny shape. SUN_MARKER_SAMPLES must be a multiple of twice
// SUN_MARKER_LOBES, so that every crest and valley is sampled.
const SUN_MARKER_RADIUS = 6.5;
const SUN_MARKER_LOBES = 10;
const SUN_MARKER_SCALLOP = 0.08;
const SUN_MARKER_SAMPLES = 60;

function waterLevel(humidity) {
    if (typeof humidity !== "number" || !isFinite(humidity))
        return 0;
    return Math.max(0, Math.min(1, humidity / 100));
}

/**
 * The top edge of the water, left to right. `level` is 0 to 1, measured up from the bottom. The
 * caller closes the shape along the bottom of the box.
 */
function waveLine(width, height, level, amplitude, wavelength, phase, samples) {
    const baseline = height * (1 - level);
    const points = [];
    for (let i = 0; i <= samples; i++) {
        const x = width * i / samples;
        points.push({
            x: x,
            y: baseline + amplitude * Math.sin(2 * Math.PI * x / wavelength + phase)
        });
    }
    return points;
}

function sunHorizon(height) {
    return height * SUN_HORIZON;
}

function sunRidge(x, width, height) {
    const offset = x / width - 0.5;
    const bell = Math.exp(-(offset * offset) / (2 * SUN_SPREAD * SUN_SPREAD));
    return height * (SUN_HORIZON + SUN_BASE - (SUN_PEAK + SUN_BASE) * bell);
}

/**
 * The position of `now` between sunrise (0) and sunset (1). It is not clamped, because values
 * outside that range mean night; check them with isDaylight(). Missing or reversed times give
 * 0.
 */
function sunTrack(now, sunrise, sunset) {
    if (!now || !sunrise || !sunset)
        return 0;
    const span = sunset.getTime() - sunrise.getTime();
    if (!isFinite(span) || span <= 0)
        return 0;
    return (now.getTime() - sunrise.getTime()) / span;
}

function isDaylight(progress) {
    return progress >= 0 && progress <= 1;
}

// The distance from the sun's centre to its outer edge, ring included.
function sunMarkerReach() {
    return SUN_MARKER_RADIUS * (1 + SUN_MARKER_SCALLOP) + SUN_MARKER_RING;
}

// The skyline, left to right. The caller closes the shape along the bottom of the tile.
function sunPath(width, height, samples) {
    const points = [];
    for (let i = 0; i <= samples; i++) {
        const x = width * i / samples;
        points.push({ x: x, y: sunRidge(x, width, height) });
    }
    return points;
}

// The sun's position on the skyline. Only meaningful while isDaylight() holds.
function sunMarker(width, height, progress) {
    const x = width * ((1 - SUN_DAY_SPAN) / 2 + progress * SUN_DAY_SPAN);
    return { x: x, y: sunRidge(x, width, height) };
}

/**
 * A circle whose radius varies by `scallop` as a fraction, once per lobe. The first point is
 * not repeated, so the caller closes the path.
 */
function scallopedCircle(cx, cy, radius, lobes, scallop, samples) {
    const points = [];
    for (let i = 0; i < samples; i++) {
        const angle = 2 * Math.PI * i / samples;
        const r = radius * (1 + scallop * Math.cos(lobes * angle));
        points.push({ x: cx + r * Math.cos(angle), y: cy + r * Math.sin(angle) });
    }
    return points;
}
