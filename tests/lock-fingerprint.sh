#!/usr/bin/env bash

# The smoke run never raises a lock, so nothing else in CI builds the fingerprint affordance.
# This walks it offscreen through every state.

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fixture_dir="$repo_root/tests/fixtures/lock-fingerprint"
test_dir="$(mktemp -d)"
qs_bin="$(command -v qs)"
trap 'rm -rf "$test_dir"' EXIT

mkdir -p "$test_dir/config/modules/lock" "$test_dir/runtime"
chmod 700 "$test_dir/runtime"

# An `import qs.<dir>` compiles every file in that directory, and the rest of the lock module
# holds a layer-shell surface, which cannot be built without a Wayland session.
ln -s "$repo_root/modules/common" "$test_dir/config/modules/common"
ln -s "$repo_root/modules/lock/LockFingerprint.qml" "$test_dir/config/modules/lock/LockFingerprint.qml"
ln -s "$repo_root/modules/lock/LockFingerprint.js" "$test_dir/config/modules/lock/LockFingerprint.js"
# CustomIcon resolves bundled names against the config root. Without this the chip draws no icon
# but still reports every treatment correctly.
ln -s "$repo_root/assets" "$test_dir/config/assets"
ln -s "$fixture_dir/shell.qml" "$test_dir/config/shell.qml"

if ! QT_QPA_PLATFORM=offscreen \
    WAYLAND_DISPLAY= \
    XDG_RUNTIME_DIR="$test_dir/runtime" \
    "$qs_bin" --no-color -p "$test_dir/config" >"$test_dir/quickshell.log" 2>&1; then
    cat "$test_dir/quickshell.log"
    echo "The fingerprint affordance did not load"
    exit 1
fi

if ! results="$(grep -o 'LOCK_FINGERPRINT .*' "$test_dir/quickshell.log")"; then
    cat "$test_dir/quickshell.log"
    echo "The fingerprint affordance never finished constructing"
    exit 1
fi

# A binding that throws still lets the walk log, so errors have to be looked for. The IPC socket
# is excluded because quickshell fails to bind it when the runtime path is long. `Cannot open`
# catches a mistyped bundled icon name, which is not a QML error.
if grep -v 'quickshell\.ipc' "$test_dir/quickshell.log" | grep -qE 'ERROR|TypeError|ReferenceError|Unable to assign|Cannot open'; then
    cat "$test_dir/quickshell.log"
    echo "The fingerprint affordance loaded with errors"
    exit 1
fi

read_field() {
    sed -n "s/.*phase=$1 .*\<$2=\([^ ]*\).*/\1/p" <<<"$results"
}

# Absent covers no reader, no enrolment and a reader unplugged mid-lock. An unknown state falls
# back to it.
for phase in absent a-fourth-state; do
    if [[ "$(read_field "$phase" visible)" != "false" ]]; then
        echo "$results"
        echo "The affordance drew itself in the $phase state"
        exit 1
    fi
done

for phase in armed rejected; do
    if [[ "$(read_field "$phase" visible)" != "true" ]]; then
        echo "$results"
        echo "The affordance did not draw itself in the $phase state"
        exit 1
    fi
done

# Both states draw the same icon, so only colour and motion tell a refusal from the invitation
# to touch.
looks="$(grep -E 'phase=(armed|rejected) ' <<<"$results" | sed -n 's/.*\(tone=[^ ]* shake=[^ ]*\).*/\1/p')"
if [[ "$(sort -u <<<"$looks" | wc -l)" -ne 2 ]]; then
    echo "$results"
    echo "The two drawn states are not visibly distinct"
    exit 1
fi

if [[ "$(read_field rejected shake)" != "true" ]]; then
    echo "$results"
    echo "The refusal did not arrive with its jolt"
    exit 1
fi

if ! layout="$(grep -o 'LOCK_FINGERPRINT_LAYOUT .*' "$test_dir/quickshell.log")"; then
    cat "$test_dir/quickshell.log"
    echo "The affordance never reported its size"
    exit 1
fi

width="$(sed -n 's/.*\<width=\([0-9]*\).*/\1/p' <<<"$layout")"
height="$(sed -n 's/.*\<height=\([0-9]*\).*/\1/p' <<<"$layout")"
if [[ -z "$width" || "$width" -lt 100 || -z "$height" || "$height" -lt 12 ]]; then
    echo "$layout"
    echo "The affordance did not lay out"
    exit 1
fi
