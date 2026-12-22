.pragma library

/**
 * What a key press does to the lock surface's reveal. Kept free of QML so that tests can cover the
 * edge cases: a bare modifier, a chord, Return, and Escape with half a password entered.
 */

var Action = {
    None: "none",
    Reveal: "reveal",
    ClearPassword: "clearPassword",
    Rest: "rest"
};

// Qt also reports `text` for keys that type nothing: a control character for chords (Ctrl-A is
// 0x01) and Return, and an empty string for modifiers and arrows.
function isTypingText(text) {
    if (!text)
        return false;

    for (var i = 0; i < text.length; ++i) {
        var code = text.charCodeAt(i);
        if (code < 0x20 || code === 0x7f)
            return false;
    }
    return true;
}

/**
 * @param revealed whether the authentication area is currently shown
 * @param text the key event's text, exactly as Qt reports it
 * @param escape whether the event's key is Escape
 * @param passwordEmpty whether the entered password is currently empty
 */
function keyAction(revealed, text, escape, passwordEmpty) {
    if (escape) {
        if (!revealed)
            return Action.None;
        // The first Escape clears, so that a half-typed password is never carried back to rest.
        return passwordEmpty ? Action.Rest : Action.ClearPassword;
    }

    if (!revealed && isTypingText(text))
        return Action.Reveal;

    return Action.None;
}
