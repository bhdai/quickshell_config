.pragma library

/**
 * Which treatment the password prompt shows and what it looks like. Kept free of QML so that tests
 * can check that the three failures stay distinguishable: a mistyped password means try again, a
 * lockout means wait, and a service failure means look at the machine.
 */

var State = {
    Idle: "idle",
    Typing: "typing",
    Authenticating: "authenticating",
    Rejected: "rejected",
    TooManyAttempts: "tooManyAttempts",
    Unavailable: "unavailable"
};

// Roles that the QML maps onto Appearance.
var Tone = {
    Neutral: "neutral",
    Progress: "progress",
    Error: "error",
    Warning: "warning",
    Unavailable: "unavailable"
};

// The same strings as LockLogic.MessageRole, repeated because a .pragma library cannot import
// another. tests/lock-auth.test.mjs checks that the two match.
var Role = {
    None: "none",
    Error: "error",
    Warning: "warning",
    Unavailable: "unavailable"
};

/**
 * @param authenticating whether a response is in flight
 * @param messageRole the role of the message on screen (LockLogic.MessageRole)
 * @param hasText whether anything is entered
 *
 * Typing outranks the failure roles, because the field belongs to the attempt being typed rather
 * than to the one that ended.
 */
function fieldState(authenticating, messageRole, hasText) {
    if (authenticating)
        return State.Authenticating;
    if (hasText)
        return State.Typing;

    switch (messageRole) {
    case Role.Error:
        return State.Rejected;
    case Role.Warning:
        return State.TooManyAttempts;
    case Role.Unavailable:
        return State.Unavailable;
    default:
        return State.Idle;
    }
}

/**
 * `copy` is the status line for states with no message from PAM. The failure states leave it empty
 * because their text comes from the result.
 */
function treatment(state) {
    switch (state) {
    case State.Typing:
        return {
            tone: Tone.Neutral,
            filled: false,
            shake: false,
            spin: false,
            fieldIcon: "lock",
            statusIcon: "lock",
            submitIcon: "arrow_forward",
            copy: "Press Enter or use the arrow to unlock"
        };

    case State.Authenticating:
        return {
            tone: Tone.Progress,
            filled: false,
            shake: false,
            spin: true,
            fieldIcon: "lock_clock",
            statusIcon: "progress_activity",
            submitIcon: "progress_activity",
            copy: "Checking password…"
        };

    case State.Rejected:
        return {
            tone: Tone.Error,
            filled: false,
            shake: true,
            spin: false,
            fieldIcon: "lock",
            statusIcon: "error",
            submitIcon: "arrow_forward",
            copy: ""
        };

    case State.TooManyAttempts:
        return {
            tone: Tone.Warning,
            filled: true,
            shake: false,
            spin: false,
            fieldIcon: "lock_clock",
            statusIcon: "timer",
            submitIcon: "arrow_forward",
            copy: ""
        };

    case State.Unavailable:
        return {
            tone: Tone.Unavailable,
            filled: true,
            shake: false,
            spin: false,
            fieldIcon: "lock_reset",
            statusIcon: "build_circle",
            submitIcon: "refresh",
            copy: ""
        };

    default:
        return {
            tone: Tone.Neutral,
            filled: false,
            shake: false,
            spin: false,
            fieldIcon: "lock",
            statusIcon: "lock",
            submitIcon: "arrow_forward",
            copy: "Enter your password"
        };
    }
}
