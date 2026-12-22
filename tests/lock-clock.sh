#!/usr/bin/env bash

# Renders the real clock and measures its size, tracking and leading, and that its width stays
# put as the digits change.

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fixture_dir="$repo_root/tests/fixtures/lock-clock"
test_dir="$(mktemp -d)"
qs_bin="$(command -v qs)"
trap 'rm -rf "$test_dir"' EXIT

mkdir -p "$test_dir/config/modules/lock" "$test_dir/config/services" "$test_dir/runtime"
chmod 700 "$test_dir/runtime"

# An `import qs.<dir>` compiles every file in that directory, and the rest of the lock module
# holds a layer-shell surface, which cannot be built without a Wayland session.
ln -s "$repo_root/modules/common" "$test_dir/config/modules/common"
ln -s "$repo_root/modules/lock/LockClock.qml" "$test_dir/config/modules/lock/LockClock.qml"
ln -s "$repo_root/services/Time.qml" "$test_dir/config/services/Time.qml"
# Time.qml throws on load without SystemSleep.
ln -s "$repo_root/services/SystemSleep.qml" "$test_dir/config/services/SystemSleep.qml"
ln -s "$repo_root/services/SystemSleepParse.js" "$test_dir/config/services/SystemSleepParse.js"
ln -s "$fixture_dir/shell.qml" "$test_dir/config/shell.qml"

if ! QT_QPA_PLATFORM=offscreen \
    WAYLAND_DISPLAY= \
    XDG_RUNTIME_DIR="$test_dir/runtime" \
    "$qs_bin" --no-color -p "$test_dir/config" >"$test_dir/quickshell.log" 2>&1; then
    cat "$test_dir/quickshell.log"
    echo "The clock did not load"
    exit 1
fi

if ! results="$(grep -o 'LOCK_CLOCK .*' "$test_dir/quickshell.log")"; then
    cat "$test_dir/quickshell.log"
    echo "The clock never finished constructing"
    exit 1
fi

measure() {
    grep -o "LOCK_CLOCK output=$1 .*" <<<"$results"
}

# A binding that throws still lets the walk log, so errors have to be looked for. The IPC socket
# is excluded because quickshell fails to bind it when the runtime path is long.
if grep -v 'quickshell\.ipc' "$test_dir/quickshell.log" | grep -qE 'ERROR|TypeError|ReferenceError|Unable to assign'; then
    cat "$test_dir/quickshell.log"
    echo "The clock loaded with errors"
    exit 1
fi

# 14.5% of 1920 exceeds the 240px ceiling and 14.5% of 1280 does not, so both sides of the clamp
# are covered. render=2 is Text.CurveRendering; a scaled distance field looks like a blown-up
# bitmap at this size.
for expected in "output=1920 size=240 tracking=-17 leading=0.86 gap=21 date=28 render=2" \
    "output=1280 size=186 tracking=-13 leading=0.86 gap=21 date=20 render=2"; do
    if ! grep -qF "$expected" <<<"$results"; then
        echo "$results"
        echo "The clock does not match the prototype: expected $expected"
        exit 1
    fi
done

for output in 1920 1280; do
    result="$(measure "$output")"
    widths="$(sed -n 's/.*widths=\([0-9,]*\).*/\1/p' <<<"$result")"
    if [[ -z "$widths" ]]; then
        echo "$result"
        echo "The walk measured nothing on a $output-wide output"
        exit 1
    fi

    IFS=',' read -r -a measured <<<"$widths"
    for width in "${measured[@]}"; do
        if [[ "$width" -le 0 ]]; then
            echo "$result"
            echo "The time drew nothing on a $output-wide output"
            exit 1
        fi
        if [[ "$width" != "${measured[0]}" ]]; then
            echo "$result"
            echo "The clock changes width as the digits change on a $output-wide output"
            exit 1
        fi
    done
done

echo "The clock matches the prototype on both outputs and holds its width:"
echo "$results"
