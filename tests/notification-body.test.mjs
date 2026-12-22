import assert from "node:assert/strict";
import test from "node:test";

import { loadQmlJs } from "./load-qml-js.mjs";

const { styledBody, previewBody } = loadQmlJs(
    new URL("../services/notification_body.js", import.meta.url),
    ["styledBody", "previewBody"],
);

test("no image tag survives in any form", () => {
    for (const body of [
        '<img src="http://x/a">',
        "<IMG SRC=http://x/a>",
        "<img/src=http://x/a>",
        "<img\nsrc=http://x/a>",
        "<img src=http://x/a",
        "< img src=http://x/a>",
        "<im<img>g src=http://x/a>",
        "<im<im<img>g>g src=http://x/a>",
        '<a href="<img src=http://x/a>">link</a>',
        '<a href="><img src=http://x/a>">link</a>',
        "<b<img src=http://x/a>",
    ])
        assert.doesNotMatch(styledBody(body), /<\s*img/i, body);
});

test("basic markup and links are kept", () => {
    const body = '<b>bold</b> <I>it</I> <a href="https://x.org">x</a><br/>';
    assert.equal(styledBody(body), body);
});

test("text that only looks like markup stays readable", () => {
    assert.equal(styledBody("a < b <me@x.org>"), "a &lt; b &lt;me@x.org>");
});

test("newlines become line breaks", () => {
    assert.equal(styledBody("one\ntwo"), "one<br>two");
});

test("the preview is one line of decoded text", () => {
    assert.equal(previewBody("<b>a</b> &amp; b\nc &lt;d&gt; &amp;lt;"), "a & b c <d> &lt;");
});

test("a missing body is empty", () => {
    assert.equal(styledBody(undefined), "");
    assert.equal(previewBody(null), "");
});
