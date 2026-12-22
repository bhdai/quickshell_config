.pragma library

/**
 * How the fingerprint chip draws each state the lock reports. It is driven by state names rather
 * than by the module's messages, which are translated and contain the reader's device name.
 */

// The same strings as LockLogic.Fingerprint, repeated because a .pragma library cannot import
// another. tests/lock-fingerprint.test.mjs checks that the two match.
var Phase = {
    Absent: "absent",
    Armed: "armed",
    Rejected: "rejected"
};

// Roles that the QML maps onto Appearance.
var Tone = {
    Neutral: "neutral",
    Error: "error"
};

/**
 * @param phase a LockLogic.Fingerprint value
 *
 * Absent covers no reader, no enrolment, an unplugged reader and a permanent stop. The chip goes
 * away rather than greying out, because a disabled control offers something that cannot happen.
 */
function treatment(phase) {
    switch (phase) {
    case Phase.Armed:
        return {
            visible: true,
            tone: Tone.Neutral,
            shake: false,
            copy: "Touch the fingerprint sensor"
        };

    case Phase.Rejected:
        return {
            visible: true,
            tone: Tone.Error,
            shake: true,
            copy: "Fingerprint not recognized. Try again."
        };

    default:
        return {
            visible: false,
            tone: Tone.Neutral,
            shake: false,
            copy: ""
        };
    }
}
