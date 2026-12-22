.pragma library

// Every security-relevant decision the lock screen makes, kept free of QML so that tests can
// prove that nothing but a PAM success ever clears the lock. Lock.qml translates PAM signals
// into the constants below and applies the effects that come back.

const State = {
    Unlocked: "unlocked",
    Locking: "locking",
    Locked: "locked",
    Authenticating: "authenticating",
};

const Event = {
    LockRequested: "lockRequested",
    Secure: "secure",
    Insecure: "insecure",
    Submit: "submit",
    Success: "success",
    FingerprintSuccess: "fingerprintSuccess",
    Failure: "failure",
    Denied: "denied",
};

const Effect = {
    RaiseLock: "raiseLock",
    Arm: "arm",
    Disarm: "disarm",
    SendResponse: "sendResponse",
    Grant: "grant",
    ReleaseLock: "releaseLock",
    ArmFingerprint: "armFingerprint",
    DisarmFingerprint: "disarmFingerprint",
    StopFingerprint: "stopFingerprint",
    RevealAuth: "revealAuth",
};

// PamResult.Enum and PamError.Enum by name rather than by number, so that an upstream reordering
// cannot silently repoint a branch.
const Result = {
    Success: "success",
    Failed: "failed",
    MaxTries: "maxTries",
    Error: "error",
};

const PamError = {
    StartFailed: "startFailed",
    TryAuthFailed: "tryAuthFailed",
    InternalError: "internalError",
};

const MessageRole = {
    None: "none",
    Error: "error",
    Warning: "warning",
    Unavailable: "unavailable",
};

// What the fingerprint chip shows. This is not a lock state: the reader runs alongside the
// password machine and cannot hold it anywhere. There is no state for a win, because the grant
// releases the lock before a frame showing it could be drawn.
const Fingerprint = {
    Absent: "absent",
    Armed: "armed",
    Rejected: "rejected",
};

/**
 * Returns { next, effects }: the caller applies the effects in order and stores `next`.
 */
function nextState(state, event) {
    switch (event) {
    case Event.LockRequested:
        return state === State.Unlocked ? transition(State.Locking, [Effect.RaiseLock]) : transition(state);

    case Event.Secure:
        // A hot reload re-raises secure, so this is reachable from any state.
        //
        // Both factors arm here rather than when the lock is requested. Until the compositor
        // confirms, it may still route input to ordinary clients, and a touch on the reader would
        // authenticate against a screen that does not yet cover the desktop.
        return transition(State.Locked, [Effect.Arm, Effect.ArmFingerprint]);

    case Event.Insecure:
        return state === State.Unlocked ? transition(state, [Effect.Disarm, Effect.DisarmFingerprint]) : transition(State.Locking, [Effect.Disarm, Effect.DisarmFingerprint]);

    case Event.Submit:
        return state === State.Locked ? transition(State.Authenticating, [Effect.SendResponse]) : transition(state);

    case Event.Success:
        // A success in any other state is late or duplicated and must not unlock.
        return state === State.Authenticating ? transition(State.Unlocked, [Effect.Grant]) : transition(state);

    case Event.FingerprintSuccess:
        // A scan can finish in either of these states. The pair is named, rather than excluding
        // Unlocked, because a success in Locking would unlock a screen the compositor has not
        // confirmed.
        return state === State.Locked || state === State.Authenticating ? transition(State.Unlocked, [Effect.Grant]) : transition(state);

    case Event.Failure:
        return state === State.Unlocked ? transition(state) : transition(State.Locked);

    case Event.Denied:
        // The compositor refused or dropped the lock. Nothing authenticated, so the request is
        // released rather than granted.
        return transition(State.Unlocked, [Effect.Disarm, Effect.DisarmFingerprint, Effect.ReleaseLock]);

    default:
        return transition(state);
    }
}

/**
 * What to do with a completed password conversation.
 *
 * `respondedThisCycle` is whether a response was sent since the context was armed. Starting the
 * context runs pam_authenticate, so a locked-out account fails before anything is typed, and
 * re-arming on that failure would spin forever and hammer the failure counter.
 *
 * Returns { event, effects, message, messageRole }: feed `event` to nextState, then apply
 * `effects`.
 */
function passwordAction(result, respondedThisCycle) {
    const rearm = respondedThisCycle ? [Effect.Arm] : [];

    switch (result) {
    case Result.Success:
        return { event: Event.Success, effects: [], message: "", messageRole: MessageRole.None };

    case Result.Failed:
        return {
            event: Event.Failure,
            effects: rearm,
            message: "Password incorrect. Try again.",
            messageRole: MessageRole.Error,
        };

    case Result.MaxTries:
        return {
            event: Event.Failure,
            effects: rearm,
            message: "Too many failed attempts. Wait a moment, then try again.",
            messageRole: MessageRole.Warning,
        };

    case Result.Error:
        return {
            event: Event.Failure,
            effects: rearm,
            message: "Password authentication is unavailable. Try again.",
            messageRole: MessageRole.Unavailable,
        };

    default:
        // An unknown result fails closed and does not retry.
        return {
            event: Event.Failure,
            effects: [],
            message: "Password authentication is unavailable. Try again.",
            messageRole: MessageRole.Unavailable,
        };
    }
}

/**
 * What to display for a completed conversation: `action` is what `passwordAction` returned,
 * `conversationMessage` the last non-prompt message PAM sent this cycle, and `errorMessage` the
 * description of a PamError.
 *
 * Anything PAM said outranks the generic copy, because pam_faillock reports a lockout as a plain
 * failure and explains it only in its message. Without that, the user is told to try again when
 * trying again is not the problem. The role still comes from the result, since message text is
 * not a reliable thing to style by.
 */
function displayMessage(action, conversationMessage, errorMessage) {
    return {
        message: conversationMessage || errorMessage || action.message,
        messageRole: action.messageRole,
    };
}

/**
 * What to do with a completed fingerprint conversation.
 *
 * `sawMessageThisCycle` is whether the module said anything since the context was armed. Error
 * means either a timed-out scan or no reader, and with no reader the module returns instantly,
 * so re-arming on it blindly is a fork loop. The module speaks only after it has claimed a
 * reader with an enrolled finger, so a message proves that the error was a timeout.
 *
 * Returns { event, effects, feedback }: `event` is null for everything but a win, because a
 * failed scan must not move the password machine.
 */
function fingerprintAction(result, sawMessageThisCycle) {
    switch (result) {
    case Result.Success:
        return { event: Event.FingerprintSuccess, effects: [], feedback: Fingerprint.Armed };

    case Result.MaxTries:
        // Under max-tries=1 this means only that the finger did not match. It re-arms without a
        // cap, because the fingerprint policy is deliberately free of pam_faillock so that a
        // lockout cannot disable the reader, and a count here would bring that lockout back.
        //
        // It reveals the authentication area because the chip is invisible at rest, where a
        // refused finger would look the same as a dead sensor.
        return { event: null, effects: [Effect.ArmFingerprint, Effect.RevealAuth], feedback: Fingerprint.Rejected };

    case Result.Error:
        return sawMessageThisCycle ? { event: null, effects: [Effect.ArmFingerprint], feedback: Fingerprint.Armed } : { event: null, effects: [Effect.StopFingerprint], feedback: Fingerprint.Absent };

    default:
        // Includes Failed, which this one-module stack never produces. Stop rather than retry a
        // result whose meaning is unknown.
        return { event: null, effects: [Effect.StopFingerprint], feedback: Fingerprint.Absent };
    }
}

// Milliseconds to wait before each re-arm of a reader that refused to start. The list is finite
// because a missing quickshell-fprint policy refuses instantly and forever.
//
// The last wait has to outlive fprintd's thirty-second idle life. fprintd enumerates readers once
// at startup, so an instance started while the reader is still re-enumerating after a resume
// reports no device until it exits, and every retry that reaches it restarts its idle timer.
// Shorter waits, or more of them, only keep that instance alive.
const FingerprintRetryDelays = [2000, 5000, 10000, 35000];

/**
 * How long to wait before the nth re-arm of a stopped reader, or a negative number once the
 * budget is spent and the stop is permanent for this lock session.
 *
 * A stop is not proof that the reader is gone: a ReleaseDevice timeout can drop it off the USB
 * bus for about a second, during which fprintd reports no device.
 *
 * @param attempt how many re-arms have already been spent this lock session, from 0
 */
function fingerprintRetryDelay(attempt) {
    return attempt < FingerprintRetryDelays.length ? FingerprintRetryDelays[attempt] : -1;
}

/**
 * `available` is whether a message has ever proven that the reader exists. It stays true between
 * scan cycles so that the chip does not blink out, and only `stopped` takes the chip away.
 */
function fingerprintState(available, stopped, feedback) {
    if (stopped || !available)
        return Fingerprint.Absent;

    return feedback === Fingerprint.Rejected ? Fingerprint.Rejected : Fingerprint.Armed;
}

/**
 * Describes a PamError for display. `event` is always null because PamContext follows this signal
 * with a completion carrying PamResult.Error, and acting on both would run the machine twice.
 */
function errorAction(pamError) {
    return {
        event: null,
        effects: [],
        message: errorMessage(pamError),
        messageRole: MessageRole.Unavailable,
    };
}

function errorMessage(pamError) {
    switch (pamError) {
    case PamError.StartFailed:
        return "Authentication is unavailable — the lock policy is missing or unusable.";
    case PamError.TryAuthFailed:
        return "Authentication is unavailable — the system auth stack failed.";
    case PamError.InternalError:
        return "Authentication is unavailable — the authentication process failed.";
    default:
        return "Authentication is unavailable.";
    }
}

function transition(next, effects) {
    return { next: next, effects: effects || [] };
}
