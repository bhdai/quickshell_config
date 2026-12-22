.pragma library

/**
 * Positions a tooltip of `size` next to `anchor` while keeping it inside `screen`.
 *
 * Rectangles are `{ x, y, width, height }` in one shared coordinate space. `preferred` is
 * "above" or "below", and `gap` is the distance between the anchor's edge and the tooltip's.
 * Returns `{ x, y, side }`, where `side` is the side actually used.
 *
 * As in Material 3's implementation, horizontal overflow shifts the tooltip along the anchor
 * and only vertical overflow flips it to the other side.
 */
function place(anchor, size, screen, preferred, gap) {
    const vertical = resolveVertical(anchor, size, screen, preferred, gap);
    return {
        x: resolveHorizontal(anchor, size, screen),
        y: vertical.y,
        side: vertical.side
    };
}

/**
 * Centres on the anchor, or aligns with the anchor's near edge on overflow so that the tooltip
 * still points at it. The final clamp only matters for a tooltip wider than the screen or an
 * anchor hanging off it.
 */
function resolveHorizontal(anchor, size, screen) {
    const left = screen.x;
    const right = screen.x + screen.width;
    const centred = anchor.x + (anchor.width - size.width) / 2;

    let x = centred;
    if (centred < left)
        x = anchor.x;
    else if (centred + size.width > right)
        x = anchor.x + anchor.width - size.width;

    return Math.max(left, Math.min(x, right - size.width));
}

// Falls back to the preferred side when neither side fits.
function resolveVertical(anchor, size, screen, preferred, gap) {
    const above = anchor.y - gap - size.height;
    const below = anchor.y + anchor.height + gap;
    const fitsAbove = above >= screen.y;
    const fitsBelow = below + size.height <= screen.y + screen.height;

    if (preferred === "above")
        return (fitsAbove || !fitsBelow) ? { y: above, side: "above" } : { y: below, side: "below" };
    return (fitsBelow || !fitsAbove) ? { y: below, side: "below" } : { y: above, side: "above" };
}
