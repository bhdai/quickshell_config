/**
 * Maps a history ring's samples to points in a plot box, measured from its top-left corner.
 */

.pragma library

// A line needs two points.
const MIN_SAMPLES = 2;

// The x axis spans the ring's whole capacity, so a plot that is still filling grows in from the
// right instead of stretching the samples it has.
function sampleX(index, count, capacity, width) {
    const stride = width / (capacity - 1);
    return width - (count - 1 - index) * stride;
}

function sampleY(value, maximum, height) {
    const fraction = maximum > 0 ? value / maximum : 0;
    return height - Math.min(Math.max(fraction, 0), 1) * height;
}

// Splits `values` into runs of consecutive readings. A non-finite sample is a gap that ends its
// run, and a run of one point is dropped.
function seriesSegments(values, maximum, capacity, width, height) {
    const segments = [];
    let run = [];

    const closeRun = () => {
        if (run.length >= MIN_SAMPLES)
            segments.push(run);
        run = [];
    };

    for (let index = 0; index < values.length; index++) {
        const value = values[index];
        if (!Number.isFinite(value)) {
            closeRun();
            continue;
        }
        run.push({
            x: sampleX(index, values.length, capacity, width),
            y: sampleY(value, maximum, height)
        });
    }
    closeRun();

    return segments;
}

// Closes a segment down to the baseline, starting where the segment starts rather than at the
// plot's left edge.
function areaPolygon(segment, height) {
    const first = segment[0];
    const last = segment[segment.length - 1];
    return [{ x: first.x, y: height }, ...segment, { x: last.x, y: height }];
}
