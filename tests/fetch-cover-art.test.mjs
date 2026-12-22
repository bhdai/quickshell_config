import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath, pathToFileURL } from 'node:url';

const script = fileURLToPath(new URL('../scripts/fetch-cover-art.sh', import.meta.url));
const PNG = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64');

function sandbox(t) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'cover-art-'));
    t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
    return dir;
}

function fetchArt(url, base) {
    return spawnSync(script, [url, base], { encoding: 'utf8' });
}

test('a url carrying shell syntax runs nothing', t => {
    const dir = sandbox(t);
    const marker = path.join(dir, 'marker');
    for (const url of [`file:///'; touch ${marker}; '`, `file:///$(touch ${marker})`, `-o${marker}`]) {
        const run = fetchArt(url, path.join(dir, 'cache', 'cover'));
        assert.notEqual(run.status, 0);
        assert.equal(run.stdout, '');
        assert.equal(fs.existsSync(marker), false, url);
    }
    assert.deepEqual(fs.readdirSync(path.join(dir, 'cache')), []);
});

test('a cover is stored under its real type and then served from the cache', t => {
    const dir = sandbox(t);
    const source = path.join(dir, 'source.jpg');
    const base = path.join(dir, 'cache', 'cover');
    fs.writeFileSync(source, PNG);

    assert.equal(fetchArt(pathToFileURL(source).href, base).stdout, `${base}.png\n`);
    assert.deepEqual(fs.readFileSync(`${base}.png`), PNG);
    assert.deepEqual(fs.readdirSync(path.dirname(base)), ['cover.png']);

    fs.rmSync(source);
    assert.equal(fetchArt(pathToFileURL(source).href, base).stdout, `${base}.png\n`);
});

test('stopping a download ends it at once and leaves no file behind', async t => {
    const dir = sandbox(t);
    const bin = path.join(dir, 'bin');
    const cache = path.join(dir, 'cache');
    const started = path.join(dir, 'started');
    fs.mkdirSync(bin);
    fs.writeFileSync(path.join(bin, 'curl'), `#!/bin/sh\n: > '${started}'\nexec sleep 5\n`, { mode: 0o755 });

    const run = spawn(script, ['https://example.invalid/a', path.join(cache, 'cover')], {
        env: { ...process.env, PATH: `${bin}:${process.env.PATH}` },
        stdio: 'ignore'
    });
    const exited = new Promise(resolve => run.on('exit', resolve));
    while (!fs.existsSync(started))
        await new Promise(resolve => setTimeout(resolve, 10));

    const stoppedAt = Date.now();
    run.kill('SIGTERM');
    assert.equal(await exited, 143);
    assert.ok(Date.now() - stoppedAt < 2000);
    assert.deepEqual(fs.readdirSync(cache), []);
});

test('the player passes the url as an argument', () => {
    const source = fs.readFileSync(new URL('../modules/mediaControls/PlayerControl.qml', import.meta.url), 'utf8');
    assert.match(source, /scripts\/fetch-cover-art\.sh/);
    assert.doesNotMatch(source, /"-c"/);
});
