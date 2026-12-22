/**
 * A charge threshold keeps the battery in UPower's `pending-charge` for most of its plugged-in
 * life: wall power is connected but no current flows. The fill colour therefore shows whether
 * wall power is attached, and the glyph shows whether the battery is actually charging.
 */

.pragma library

var Glyph = {
    // The battery's own terminal cap.
    Nob: "nob",
    Bolt: "bolt",
};

// `percentage` is a 0..1 fraction.
function pickGlyph(state) {
    // A bolt beside a bar that cannot rise reads as a stuck indicator.
    if (state.percentage >= 1)
        return Glyph.Nob;
    return state.isCharging ? Glyph.Bolt : Glyph.Nob;
}

function usesChargingFill(state) {
    return state.isPluggedIn;
}

function nobFilled(state) {
    return state.percentage >= 1;
}
