#!/usr/bin/env bash

# Checks that the indicator is wired to the recorder's real state file: it opens when the file
# appears, counts from the start time in the name, and gives its width back when the file goes.

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fixture_dir="$repo_root/tests/fixtures/recording-indicator"
test_dir="$(mktemp -d)"
qs_bin="$(command -v qs)"
trap 'rm -rf "$test_dir"' EXIT

mkdir -p "$test_dir/config/services" "$test_dir/runtime"
chmod 700 "$test_dir/runtime"

ln -s "$repo_root/modules" "$test_dir/config/modules"
ln -s "$repo_root/assets" "$test_dir/config/assets"
ln -s "$repo_root/services/screen_recording.js" "$test_dir/config/services/screen_recording.js"
ln -s "$repo_root/services/ScreenRecording.qml" "$test_dir/config/services/ScreenRecording.qml"
ln -s "$fixture_dir/shell.qml" "$test_dir/config/shell.qml"

# Named exactly as capture-screenrecording names its files. A clock that counted from when the
# shell noticed the file would read a couple of seconds instead of 65.
started="$(date -d '65 seconds ago' +'%Y-%m-%d_%H-%M-%S')"
echo "$HOME/Videos/screenrecording-$started.mp4" >"$test_dir/runtime/screenrecording-filename"

if ! DBUS_SYSTEM_BUS_ADDRESS="unix:path=$test_dir/no-system-bus" \
    QT_QPA_PLATFORM=offscreen \
    WAYLAND_DISPLAY= \
    XDG_RUNTIME_DIR="$test_dir/runtime" \
    "$qs_bin" --no-color -p "$test_dir/config" >"$test_dir/quickshell.log" 2>&1; then
    cat "$test_dir/quickshell.log"
    echo "The recording indicator did not build"
    exit 1
fi

if ! results="$(grep -o 'RECORDING .*' "$test_dir/quickshell.log")"; then
    cat "$test_dir/quickshell.log"
    echo "The recording indicator never reported a state"
    exit 1
fi

field_of() {
    sed -n "s/.*name=$1 .*$2=\([^ ]*\).*/\1/p" <<<"$results"
}

# A ligature the font lacks renders as the literal string, many times wider than a glyph.
glyph_width="$(field_of recording glyph)"
if [[ -z "$glyph_width" || "$glyph_width" -gt 20 ]]; then
    echo "screen_record did not resolve to a glyph (width $glyph_width): $results"
    exit 1
fi

if [[ "$(field_of recording visible)" != "true" ]]; then
    echo "a running recording left the indicator out of the row: $results"
    exit 1
fi

width="$(field_of recording width)"
if [[ "$width" -lt 30 ]]; then
    echo "the recording pill did not open to a legible width ($width): $results"
    exit 1
fi

if [[ "$(field_of recording hasClock)" != "true" ]]; then
    echo "the recorder's filename carried a timestamp but no clock was shown: $results"
    exit 1
fi

# Allows for the second the fixture takes to start.
clock="$(field_of recording clock)"
if [[ "$clock" != "1:05" && "$clock" != "1:06" ]]; then
    echo "the clock read $clock for a recording started 65s ago: $results"
    exit 1
fi

# A pill that never closes would sit in the bar all session.
if [[ "$(field_of stopped width)" != "0" ]]; then
    echo "the pill kept its width after the recording stopped: $results"
    exit 1
fi

if [[ "$(field_of stopped visible)" != "false" ]]; then
    echo "the pill stayed in the row after the recording stopped: $results"
    exit 1
fi
