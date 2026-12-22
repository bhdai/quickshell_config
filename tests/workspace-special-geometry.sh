#!/usr/bin/env bash

# The special-workspace overlay is drawn over the dot row, so raising a special must not change
# the widget's width. This builds the real widget and measures it both ways.

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fixture_dir="$repo_root/tests/fixtures/workspace-special-geometry"
test_dir="$(mktemp -d)"
qs_bin="$(command -v qs)"
trap 'rm -rf "$test_dir"' EXIT

mkdir -p "$test_dir/config/modules/bar" "$test_dir/runtime"
chmod 700 "$test_dir/runtime"

# An `import qs.<dir>` compiles every file in that directory, and the rest of modules/bar pulls
# in half the services.
ln -s "$repo_root/modules/common" "$test_dir/config/modules/common"
ln -s "$repo_root/assets" "$test_dir/config/assets"
ln -s "$repo_root/modules/bar/WorkspaceIndicator.qml" "$test_dir/config/modules/bar/WorkspaceIndicator.qml"
ln -s "$repo_root/modules/bar/WorkspaceModel.js" "$test_dir/config/modules/bar/WorkspaceModel.js"
ln -s "$fixture_dir/shell.qml" "$test_dir/config/shell.qml"

log="$test_dir/load.log"

# Timed out because a measurement that throws never reaches Qt.quit().
if ! QT_QPA_PLATFORM=offscreen \
    WAYLAND_DISPLAY= \
    XDG_RUNTIME_DIR="$test_dir/runtime" \
    timeout 20 "$qs_bin" --no-color -p "$test_dir/config" >"$log" 2>&1; then
    cat "$log"
    echo "The workspace indicator did not load"
    exit 1
fi

# A binding that throws still lets the measurement log, so errors have to be looked for.
# Hyprland's socket is absent by design here, and its singleton says so on every call.
if grep -v 'quickshell\.ipc\|Hyprland' "$log" | grep -qE 'ERROR|TypeError|ReferenceError|Unable to assign'; then
    cat "$log"
    echo "The workspace indicator loaded with errors"
    exit 1
fi

resting="$(grep -oP '(?<=RESTING )\d+' "$log" | tail -1)"
raised="$(grep -oP '(?<=RAISED )\d+' "$log" | tail -1)"
reveal="$(grep -oP '(?<=REVEAL )[\d.]+' "$log" | tail -1)"

if [[ -z "$resting" || -z "$raised" || -z "$reveal" ]]; then
    cat "$log"
    echo "The workspace indicator never reported its width"
    exit 1
fi

# Five slots at 18 px, four 3 px gaps, 10 px of padding at each outer edge.
if [[ "$resting" != 122 ]]; then
    echo "Expected a resting width of 122, got $resting"
    exit 1
fi

if [[ "$raised" != "$resting" ]]; then
    echo "Raising a special moved the widget's width: $resting -> $raised"
    exit 1
fi

# The blur and the overlay share one driver, so this also shows the overlay fully faded in.
if [[ "$reveal" != 1 ]]; then
    echo "Expected the special reveal to have settled at 1, got $reveal"
    exit 1
fi

echo "The workspace indicator is ${resting}px wide with a special raised and with none"
