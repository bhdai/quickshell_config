import assert from "node:assert/strict";
import path from "node:path";
import test from "node:test";

import { blocks, read } from "./qml-source.mjs";

const repoRoot = path.dirname(path.dirname(new URL(import.meta.url).pathname));
const lockDir = path.join(repoRoot, "modules", "lock");
const servicesDir = path.join(repoRoot, "services");

const cluster = read(lockDir, "LockStatusCluster.qml");
const surface = read(lockDir, "LockSurface.qml");
const statusIcons = read(repoRoot, "modules", "bar", "StatusIcons.qml");

function withoutComments(source) {
    return source.replace(/\/\*[\s\S]*?\*\//g, "").replace(/\/\/.*$/gm, "");
}

test("the cluster is instantiated exactly once in the surface", () => {
    assert.equal(blocks(surface, "LockStatusCluster").length, 1);
});

test("the battery renders only when a laptop battery is present", () => {
    const gated = blocks(cluster, "Loader").filter(block => /active:\s*Battery\.available/.test(block));

    assert.equal(gated.length, 1);
    assert.match(gated[0], /Battery\.percentage/);
});

// Not BatteryIndicator, whose MouseArea would be a dead zone on a surface where a click
// anywhere opens the password prompt.
test("the battery is the shared bar widget rather than a lock-owned copy", () => {
    const [battery] = blocks(cluster, "BatteryBody");

    assert.ok(battery, "the battery is not drawn with BatteryBody");
    assert.match(battery, /percentage:\s*Battery\.percentage/);

    assert.doesNotMatch(withoutComments(cluster), /BatteryIndicator|MouseArea\s*\{/);
    // The parts BatteryBody composes stay behind it, so the glyph rule lives in one place.
    assert.doesNotMatch(withoutComments(cluster), /ClippedProgressBar|"bolt"|"power"/);
});

// Overriding the body size, glyph or text style would make the lock screen drift from the bar.
// Only the foreground differs, because it draws on the wallpaper.
test("the battery body is left at the size the bar leaves it", () => {
    const [battery] = blocks(cluster, "BatteryBody");

    assert.doesNotMatch(battery, /valueBarWidth:|valueBarHeight:|font:|radius:|glyphSize:/);
});

test("both status clusters size their icons from one token", () => {
    assert.match(cluster, /iconSize:\s*Appearance\.sizes\.statusIcon/);
    assert.match(statusIcons, /iconSize:\s*Appearance\.sizes\.statusIcon/);
});

// A missing icon and no connection look identical, so the icon always renders and
// NetworkParse's fallback shows the disconnected case.
test("the network icon is never gated behind a condition", () => {
    const [icon] = blocks(cluster, "CustomIcon").filter(block => /Network\.symbol/.test(block));

    assert.ok(icon, "the network icon is not a CustomIcon");
    assert.doesNotMatch(icon, /^\s*(visible|active|enabled):/m);

    const gatedLoaders = blocks(cluster, "Loader").filter(block => /Network\./.test(block));
    assert.deepEqual(gatedLoaders, []);
});

test("the network symbol comes from the existing selection rather than a second copy", () => {
    for (const name of ["LockStatusCluster.qml", "LockSurface.qml"]) {
        const code = withoutComments(read(lockDir, name));
        assert.doesNotMatch(code, /pickNetworkSymbol|network-wireless|network-wired/, `${name} reimplements the symbol choice`);
    }
});

// The name would tell a passer-by which network the machine is on.
test("no network name reaches the lock surface", () => {
    const code = withoutComments(cluster);

    assert.doesNotMatch(code, /networkName|ssid|Ssid|SSID/);
});

test("the keyboard layout is seeded on the compositor-confirmed lock", () => {
    assert.match(cluster, /Lock\.secure/);
    assert.match(cluster, /KeyboardLayout\.refresh\(\)/);
});

test("the keyboard icon is the shipped asset, drawn like the network icon", () => {
    const [icon] = blocks(cluster, "CustomIcon").filter(block => /input-keyboard-symbolic/.test(block));

    assert.ok(icon, "the keyboard icon is not the shipped input-keyboard-symbolic asset");
    assert.match(icon, /colorize: true/);
});

test("the layout indicator reads the service rather than running its own query", () => {
    const code = withoutComments(cluster);

    assert.match(code, /KeyboardLayout\.layout/);
    assert.doesNotMatch(code, /Process\s*\{|hyprctl/);
});

// A subprocess must not repeat for the whole lock duration. A one-shot read on an edge is fine.
test("nothing in the lock module or the layout service polls", () => {
    const sources = [
        ["LockStatusCluster.qml", cluster],
        ["LockSurface.qml", surface],
        ["KeyboardLayout.qml", read(servicesDir, "KeyboardLayout.qml")],
    ];

    for (const [name, source] of sources)
        assert.doesNotMatch(withoutComments(source), /Timer\s*\{|Component\.onCompleted:\s*running\s*=/, `${name} polls`);
});

test("the layout query runs only when it is asked to", () => {
    const [process] = blocks(read(servicesDir, "KeyboardLayout.qml"), "Process");

    assert.doesNotMatch(withoutComments(process), /^\s*running:\s*true/m);
});

// A dead UPower must never gate PAM, so nothing on the unlock path may wait on a status
// service.
test("nothing on the lock path names a status service", () => {
    const onPath = [
        ["LockModule.qml", read(lockDir, "LockModule.qml")],
        ["Lock.qml", read(servicesDir, "Lock.qml")],
    ];

    for (const [name, source] of onPath)
        assert.doesNotMatch(withoutComments(source), /\b(Battery|Network|KeyboardLayout)\b/, `${name} depends on a status service`);
});
