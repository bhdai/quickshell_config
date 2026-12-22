.pragma library

/**
 * Allocates widths for a fixed-width row of equal buttons, where a held button grows by
 * taking space from its immediate visible neighbours.
 *
 * `visibility` holds one flag per row slot; hidden slots get 0. `pressedIndex` indexes the
 * same slots, or is -1. `pressGrowth` is what a button with two neighbours gains, already
 * scaled by the press animation's progress; a button at the row's edge gains half.
 *
 * The widths are whole pixels that, with the spacing, always sum to `totalWidth`. A neighbour
 * never shrinks past half its resting width, which caps the growth.
 */
function allocateWidths(visibility, totalWidth, spacing, pressedIndex, pressGrowth) {
    const widths = visibility.map(() => 0);
    const shown = [];
    for (let i = 0; i < visibility.length; ++i) {
        if (visibility[i])
            shown.push(i);
    }
    if (shown.length === 0)
        return widths;

    const base = (totalWidth - spacing * (shown.length - 1)) / shown.length;
    for (const slot of shown)
        widths[slot] = base;

    const position = shown.indexOf(pressedIndex);
    const neighbours = [];
    if (position >= 0 && pressGrowth > 0) {
        if (position > 0)
            neighbours.push(shown[position - 1]);
        if (position < shown.length - 1)
            neighbours.push(shown[position + 1]);
    }
    if (neighbours.length > 0) {
        const shrink = Math.min(pressGrowth / 2, base / 2);
        for (const slot of neighbours)
            widths[slot] = base - shrink;
        widths[pressedIndex] = base + shrink * neighbours.length;
    }

    return snapToPixels(widths, shown, totalWidth, spacing);
}

/**
 * Rounds each button's left edge rather than its width. Rounding widths one by one would
 * accumulate errors and shift every button to the right of the pressed one.
 */
function snapToPixels(widths, shown, totalWidth, spacing) {
    const snapped = widths.map(() => 0);
    let edge = 0;
    let lastSlot = -1;
    let lastEdge = 0;

    for (const slot of shown) {
        const rounded = Math.round(edge);
        if (lastSlot >= 0)
            snapped[lastSlot] = rounded - spacing - lastEdge;
        lastSlot = slot;
        lastEdge = rounded;
        edge += widths[slot] + spacing;
    }
    snapped[lastSlot] = totalWidth - lastEdge;

    return snapped;
}
