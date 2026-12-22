import assert from "node:assert/strict";
import test from "node:test";

import { loadQmlJs } from "./load-qml-js.mjs";

const { Action, keyAction } = loadQmlJs(
    new URL("../modules/lock/LockReveal.js", import.meta.url),
    ["Action", "keyAction"],
);

function press({ revealed = false, text = "", escape = false, passwordEmpty = true } = {}) {
    return keyAction(revealed, text, escape, passwordEmpty);
}

test("a printable character at rest reveals the authentication area", () => {
    assert.equal(press({ text: "a" }), Action.Reveal);
    assert.equal(press({ text: "7" }), Action.Reveal);
    assert.equal(press({ text: " " }), Action.Reveal);
    assert.equal(press({ text: "é" }), Action.Reveal);
});

// Qt also reports control characters for chords and Return, and an empty string for modifiers
// and arrows. Revealing on those would fire on a stray Shift press.
test("a key that types nothing leaves the resting view alone", () => {
    assert.equal(press({ text: "" }), Action.None);
    assert.equal(press({ text: "\r" }), Action.None);
    assert.equal(press({ text: "\b" }), Action.None);
    assert.equal(press({ text: "" }), Action.None);
    assert.equal(press({ text: "" }), Action.None);
});

test("typing while already revealed changes nothing — the field has the character", () => {
    assert.equal(press({ revealed: true, text: "a" }), Action.None);
});

test("escape from an empty field returns to rest", () => {
    assert.equal(press({ revealed: true, escape: true, passwordEmpty: true }), Action.Rest);
});

// Escape empties the field before it dismisses the prompt, so a half-typed password is never
// carried back into the resting view.
test("escape with entered text clears the text rather than dismissing", () => {
    assert.equal(press({ revealed: true, escape: true, passwordEmpty: false }), Action.ClearPassword);
});

test("escape at rest does nothing — there is nothing to dismiss", () => {
    assert.equal(press({ revealed: false, escape: true }), Action.None);
});

test("escape is decided by the key, not by the text it carries", () => {
    assert.equal(press({ revealed: true, text: "", escape: true }), Action.Rest);
});
