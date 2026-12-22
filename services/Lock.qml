pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pam
import "LockLogic.js" as LockLogic

/**
 * Owns everything security-relevant about the lock screen: the state machine, the PAM
 * conversations and the persisted lock state.
 *
 * The surface reads this singleton and calls `submit()`. It never sees the WlSessionLock, so the
 * view layer has nothing on which it could set `locked`. Only `priv.grant()` unlocks, and it is
 * reachable only from a PamResult.Success.
 *
 * The password and the fingerprint run in two contexts against two policies at the same time.
 * pam_fprintd blocks for up to ninety seconds without calling the conversation function, so under
 * one combined policy the password could not be submitted during a scan. The first success wins,
 * and a rejected finger does not disturb the password conversation.
 *
 * Three behaviours are correct but surprising:
 *
 * - An expired password still unlocks. PamContext calls only pam_authenticate, so the account
 *   stack never runs. That suits a locker, which guards a session that is already authenticated;
 *   hyprlock and swaylock behave the same way.
 * - Clearing `password` does not zero memory. QML strings are immutable and garbage collected, so
 *   the password is dropped as early as possible instead.
 * - The fingerprint context keeps the reader claimed for the whole lock, so nothing else can use
 *   it while the screen is locked. That is the price of unlocking with a single touch.
 */
Singleton {
    id: root

    // Drives WlSessionLock.locked, and is the only thing that does. It is readonly and backed by an
    // object that nothing outside this file can name, so nothing else can clear the lock.
    readonly property bool lockRequested: persist.locked

    // Confirmed by the compositor: every output is covered. `lockRequested` is only the request.
    readonly property bool secure: priv.secure

    readonly property string lockState: priv.lockState
    readonly property string message: priv.message

    // A LockLogic.MessageRole. The surface styles the outcome by this rather than by the message
    // text, which PAM modules translate and reword.
    readonly property string messageRole: priv.messageRole

    // Held here rather than on a surface so that the fields on every output stay in sync.
    property string password: ""

    // The length of the last response. The password is dropped at submit, so this is what lets the
    // field keep showing its dots while authentication is in flight.
    property int submittedLength: 0

    // Whether the surfaces show the authentication area. This is view state, held here only so that
    // every output reveals and dismisses together. Nothing reads it on the way to a grant.
    property bool authRevealed: false

    readonly property bool acceptingInput: priv.lockState === LockLogic.State.Locked && priv.promptReady && pam.active
    readonly property bool authenticating: priv.lockState === LockLogic.State.Authenticating

    // A LockLogic.Fingerprint. It stays Absent until the reader has spoken, so a machine with no
    // reader, no enrolment or no fprintd offers nothing.
    readonly property string fingerprintState: LockLogic.fingerprintState(priv.fingerprintAvailable, priv.fingerprintStopped, priv.fingerprintFeedback)

    // Taken from the conversation, so changing the PAM policy does not require changing the UI.
    readonly property string prompt: priv.promptReady ? pam.message : ""
    readonly property bool echoResponse: pam.responseVisible

    function requestLock(): bool {
        priv.dispatch(LockLogic.Event.LockRequested);
        return persist.locked;
    }

    function submit(): void {
        if (!root.acceptingInput)
            return;
        priv.dispatch(LockLogic.Event.Submit);
    }

    // Reported by the lock host. `secure` rises again on every hot reload that keeps the lock.
    function reportSecure(secure: bool): void {
        priv.secure = secure;
        priv.dispatch(secure ? LockLogic.Event.Secure : LockLogic.Event.Insecure);
    }

    // `locked` can go false without QML asking, because the compositor sends `finished` when it
    // denies the lock or hands it to someone else. Nothing authenticated, so this is a denial
    // rather than an unlock.
    function reportLocked(locked: bool): void {
        if (!locked && persist.locked)
            priv.dispatch(LockLogic.Event.Denied);
    }

    onPasswordChanged: {
        // Typing starts a new attempt, so the verdict on the last one goes. The lockout notice cannot
        // be lost this way: that failure leaves the context un-armed, with nothing to type into.
        if (root.password.length > 0) {
            priv.message = "";
            priv.messageRole = LockLogic.MessageRole.None;
        }

        // An abandoned password must not stay on screen, where its characters can be counted.
        if (root.password.length > 0 && priv.lockState === LockLogic.State.Locked)
            idleClear.restart();
        else
            idleClear.stop();
    }

    // A reload matches this object by its index among the singleton's children. Adding a child above
    // it while the screen is locked drops the persisted state, and the lock with it.
    PersistentProperties {
        id: persist

        // If this did not survive a reload, saving any loaded QML file while locked would open the
        // screen: the new generation starts with false, and the binding passes that straight to the
        // compositor.
        property bool locked: false
    }

    Timer {
        id: idleClear

        interval: 10000
        onTriggered: root.password = ""
    }

    // Every arm of the reader goes through this delay. Restarting a context from inside its own
    // completion handler would depend on emission order, and if the stop-or-retry decision is ever
    // wrong, the delay limits a fork loop to a few attempts a second.
    Timer {
        id: fingerprintArm

        // Held apart from `interval` because the retry path writes a backoff there.
        readonly property int promptInterval: 250

        interval: promptInterval
        onTriggered: priv.armFingerprint()
    }

    // A rejected scan re-arms at once and the module greets the new cycle within milliseconds, so
    // without this hold the feedback would be replaced before it could be read.
    Timer {
        id: fingerprintFeedbackHold

        interval: 2000
        onTriggered: priv.fingerprintFeedback = LockLogic.Fingerprint.Armed
    }

    // Unnamed outside this file, so `Lock.submit()` is the whole of the view layer's reach.
    QtObject {
        id: priv

        property string lockState: LockLogic.State.Unlocked
        property bool secure: false
        property string message: ""
        property string messageRole: LockLogic.MessageRole.None

        // Makes a second success in the same lock a no-op.
        property bool granted: false

        // Whether a response was sent since the context was armed. See LockLogic.passwordAction.
        property bool respondedThisCycle: false

        // One response per prompt, never replayed, which is what stops a multi-prompt stack from
        // degrading into a single factor.
        property bool promptReady: false

        property string lastErrorMessage: ""

        // Whether the reader has spoken during this lock. The module speaks only after it has claimed a
        // reader with an enrolled finger, so one message is the whole availability check. It is not
        // reset between scans, so the chip does not blink out.
        property bool fingerprintAvailable: false

        // Reset on every arm. See LockLogic.fingerprintAction.
        property bool fingerprintSawMessage: false

        // Set once the retry budget is spent. Only a new lock clears it.
        property bool fingerprintStopped: false

        // Re-arms spent on a reader that refused to start. Any message resets it, because a module that
        // spoke has claimed a working reader.
        property int fingerprintRetries: 0

        property string fingerprintFeedback: LockLogic.Fingerprint.Armed

        // The last non-prompt message PAM sent this cycle, and the only evidence of an account lockout.
        property string conversationMessage: ""

        function dispatch(event: string): void {
            const transition = LockLogic.nextState(priv.lockState, event);
            priv.lockState = transition.next;
            priv.applyEffects(transition.effects);
        }

        function applyEffects(effects: var): void {
            for (const effect of effects) {
                switch (effect) {
                case LockLogic.Effect.RaiseLock:
                    priv.granted = false;
                    root.authRevealed = false;
                    priv.fingerprintAvailable = false;
                    priv.fingerprintStopped = false;
                    priv.fingerprintRetries = 0;
                    priv.fingerprintFeedback = LockLogic.Fingerprint.Armed;
                    persist.locked = true;
                    break;
                case LockLogic.Effect.ReleaseLock:
                    persist.locked = false;
                    break;
                case LockLogic.Effect.Arm:
                    priv.arm();
                    break;
                case LockLogic.Effect.Disarm:
                    priv.disarm();
                    break;
                case LockLogic.Effect.SendResponse:
                    priv.sendResponse();
                    break;
                case LockLogic.Effect.Grant:
                    priv.grant();
                    break;
                case LockLogic.Effect.ArmFingerprint:
                    priv.requestFingerprintArm();
                    break;
                case LockLogic.Effect.DisarmFingerprint:
                    priv.disarmFingerprint();
                    break;
                case LockLogic.Effect.StopFingerprint:
                    priv.stopOrRetryFingerprint();
                    break;
                case LockLogic.Effect.RevealAuth:
                    root.authRevealed = true;
                    break;
                }
            }
        }

        function arm(): void {
            // `secure` rises again on every hot reload that keeps the lock.
            if (pam.active)
                return;

            priv.respondedThisCycle = false;
            priv.promptReady = false;
            priv.lastErrorMessage = "";
            priv.conversationMessage = "";
            pam.start();

            // A bad policy path or an unresolvable user logs and returns without emitting anything, so
            // the active flag is the only evidence that a conversation exists.
            if (!pam.active) {
                const action = LockLogic.errorAction(LockLogic.PamError.StartFailed);
                priv.message = priv.lastErrorMessage || action.message;
                priv.messageRole = action.messageRole;
            }
        }

        function disarm(): void {
            if (pam.active)
                pam.abort();
        }

        function requestFingerprintArm(): void {
            if (priv.fingerprintStopped)
                return;

            // The retry path may have left a backoff here.
            fingerprintArm.interval = fingerprintArm.promptInterval;
            fingerprintArm.restart();
        }

        function armFingerprint(): void {
            if (priv.fingerprintStopped || fingerprint.active)
                return;

            priv.fingerprintSawMessage = false;
            fingerprint.start();

            // A missing quickshell-fprint policy, or a reader in mid-reset, returns false without
            // emitting anything, so no completion will arrive. Only spending the retry budget tells the
            // two apart.
            if (!fingerprint.active)
                priv.stopOrRetryFingerprint();
        }

        // A stop is a verdict on this attempt rather than on the reader, which can wedge and come back
        // within seconds, so the budget is spent before the chip goes away for the rest of the lock.
        function stopOrRetryFingerprint(): void {
            const delay = LockLogic.fingerprintRetryDelay(priv.fingerprintRetries);
            if (delay < 0) {
                priv.fingerprintStopped = true;
                return;
            }

            priv.fingerprintRetries += 1;
            fingerprintArm.interval = delay;
            fingerprintArm.restart();
        }

        function disarmFingerprint(): void {
            fingerprintArm.stop();
            fingerprintFeedbackHold.stop();

            // abort() cuts the conversation's signals before deleting it, so nothing can arrive
            // afterwards.
            if (fingerprint.active)
                fingerprint.abort();
        }

        function sendResponse(): void {
            pam.respond(root.password);
            priv.respondedThisCycle = true;
            priv.promptReady = false;
            root.submittedLength = root.password.length;
            root.password = "";
        }

        function grant(): void {
            if (priv.granted)
                return;

            priv.granted = true;
            priv.disarm();
            priv.disarmFingerprint();

            // Cleared before the lock is released, so that a fingerprint win never leaves a half-typed
            // password behind.
            root.password = "";
            root.submittedLength = 0;
            priv.message = "";
            priv.messageRole = LockLogic.MessageRole.None;
            persist.locked = false;

            // A fingerprint touch is not compositor input, so nothing else wakes the display and the
            // user would be handed an unlocked desktop on a black screen.
            Hyprland.dispatch('hl.dsp.dpms({ action = "enable" })');
        }

        function resultName(result: int): string {
            switch (result) {
            case PamResult.Success:
                return LockLogic.Result.Success;
            case PamResult.Failed:
                return LockLogic.Result.Failed;
            case PamResult.MaxTries:
                return LockLogic.Result.MaxTries;
            case PamResult.Error:
                return LockLogic.Result.Error;
            default:
                return "unknown";
            }
        }

        function errorName(error: int): string {
            switch (error) {
            case PamError.StartFailed:
                return LockLogic.PamError.StartFailed;
            case PamError.TryAuthFailed:
                return LockLogic.PamError.TryAuthFailed;
            case PamError.InternalError:
                return LockLogic.PamError.InternalError;
            default:
                return "unknown";
            }
        }
    }

    PamContext {
        id: pam

        // configDirectory is left at its /etc/pam.d default. A relative one resolves against this QML
        // file, which would make the authentication policy user-writable: a complete bypass. `user` is
        // left unset so that it resolves to the uid of this process, which owns the session.
        config: "quickshell-lock"

        onPamMessage: {
            if (pam.responseRequired) {
                priv.promptReady = true;
                return;
            }

            // Non-prompt messages carry what the result code cannot, notably the lockout text.
            priv.conversationMessage = pam.message;
            priv.message = pam.message;
            priv.messageRole = pam.messageIsError ? LockLogic.MessageRole.Error : LockLogic.MessageRole.None;
        }

        onCompleted: result => {
            const action = LockLogic.passwordAction(priv.resultName(result), priv.respondedThisCycle);
            priv.dispatch(action.event);

            const display = LockLogic.displayMessage(action, priv.conversationMessage, priv.lastErrorMessage);
            priv.message = display.message;
            priv.messageRole = display.messageRole;
            priv.applyEffects(action.effects);
        }

        // Diagnostic only: a completed(PamResult.Error) always follows, and that completion is the
        // single terminal transition.
        onError: error => {
            priv.lastErrorMessage = LockLogic.errorAction(priv.errorName(error)).message;
        }
    }

    PamContext {
        id: fingerprint

        // A separate root-owned policy with pam_fprintd at max-tries=1 and deliberately no failure
        // counter, so that a password lockout cannot disable the reader. The retry loop lives in QML
        // so that the module cannot block for ninety seconds in one call.
        config: "quickshell-fprint"

        onPamMessage: {
            // This stack has no prompt that needs a response, so none is ever sent.
            priv.fingerprintSawMessage = true;
            priv.fingerprintAvailable = true;

            priv.fingerprintRetries = 0;
        }

        onCompleted: result => {
            const action = LockLogic.fingerprintAction(priv.resultName(result), priv.fingerprintSawMessage);

            priv.fingerprintFeedback = action.feedback;
            if (action.feedback === LockLogic.Fingerprint.Rejected)
                fingerprintFeedbackHold.restart();

            // Only a win is dispatched. A failed scan leaves the password machine and its message
            // exactly as they were.
            if (action.event)
                priv.dispatch(action.event);

            priv.applyEffects(action.effects);
        }
    }

    IpcHandler {
        target: "lock"

        // hypridle's lock_cmd matches on the returned value, because `qs ipc call` exits 0 even when
        // the target or function is missing.
        function lock(): bool {
            return root.requestLock();
        }

        // There is deliberately no unlock: any process of the same user could clear the lock without
        // authenticating.
        function isLocked(): bool {
            return root.secure;
        }
    }
}
