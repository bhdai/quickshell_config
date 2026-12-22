/**
 * Warning thresholds for the Performance cards. A warning depends only on the current reading.
 * There is deliberately no debounce or hysteresis, which would let the colour disagree with the
 * figure and the stated threshold.
 */

.pragma library

// The bar's thresholds as 0-1 fractions. `tests/warning-state.test.mjs` checks that the two
// stay in agreement.
const CPU_USAGE = 0.9;
const MEMORY_USAGE = 0.9;
const SWAP_USAGE = 0.8;

const STORAGE_OCCUPANCY = 0.9;

// A fraction of the sensor's own critical limit, so that the warning arrives before the limit
// does.
const TEMPERATURE_CRITICAL_FRACTION = 0.9;

/**
 * A reading that is null or NaN has not been taken, and never warns.
 */
function atThreshold(reading, threshold) {
    return typeof reading === "number" && Number.isFinite(reading) && reading >= threshold;
}

/**
 * Both arguments are in degrees Celsius. Without a usable limit the temperature never warns. A
 * limit at or below zero counts as unusable, because every reading would exceed it.
 */
function temperatureWarning(celsius, criticalCelsius) {
    const known = typeof criticalCelsius === "number" && Number.isFinite(criticalCelsius) && criticalCelsius > 0;
    if (!known)
        return false;
    return atThreshold(celsius, criticalCelsius * TEMPERATURE_CRITICAL_FRACTION);
}
