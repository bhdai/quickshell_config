.pragma library

/**
 * What a press on a lock-screen power control does, and how the control reads while it waits for a
 * confirming press. The confirmation protects unsaved work. It is not a security gate, because
 * anyone at the machine can already hold the physical power button.
 */

var Action = {
    Suspend: "suspend",
    Reboot: "reboot",
    PowerOff: "poweroff"
};

// Display order, left to right, with the least destructive first.
var Actions = [Action.Suspend, Action.Reboot, Action.PowerOff];

function requiresConfirmation(action) {
    return action !== Action.Suspend;
}

/**
 * @param action the control that was pressed
 * @param pending the action currently awaiting confirmation, "" if none
 * @returns {{pending: string, invoke: string}} the new awaiting-confirmation action, and
 *          the action to run now — "" for neither
 */
function press(action, pending) {
    // A press on another control moves the confirmation there instead of running the armed action, so
    // backing out of one destructive action never triggers it.
    if (!requiresConfirmation(action) || pending === action)
        return {
            pending: "",
            invoke: action
        };

    return {
        pending: action,
        invoke: ""
    };
}

// Restart and shutdown use shipped icon assets and suspend uses the icon font, so exactly one of
// these two functions answers for any action.

function symbol(action) {
    switch (action) {
    case Action.Suspend:
        return "dark_mode";
    default:
        return "";
    }
}

function iconSource(action) {
    switch (action) {
    case Action.Reboot:
        return "system-reboot-symbolic.svg";
    case Action.PowerOff:
        return "system-shutdown-symbolic.svg";
    default:
        return "";
    }
}

function label(action, pending) {
    if (action === pending)
        return "Confirm";

    switch (action) {
    case Action.Suspend:
        return "Suspend";
    case Action.Reboot:
        return "Restart";
    case Action.PowerOff:
        return "Shut down";
    default:
        return "";
    }
}
