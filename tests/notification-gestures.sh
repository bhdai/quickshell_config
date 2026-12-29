#!/usr/bin/env bash

# Drives the notification panel and the popups with a synthetic pointer. The service runs on a
# private session bus with its own HOME, so the desktop's notifications are not touched.

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fixture_dir="$repo_root/tests/fixtures/notification-gestures"
test_dir="$(mktemp -d)"
trap 'rm -rf "$test_dir"' EXIT

mkdir -p "$test_dir/config" "$test_dir/home/.cache/notifications"
mkdir -m 700 "$test_dir/runtime"
ln -s "$repo_root/assets" "$test_dir/config/assets"

# An `import qs.<dir>` compiles every file in that directory, and a PanelWindow does not compile
# offscreen, so the tree leaves out everything that leads to one.
link() {
    mkdir -p "$test_dir/config/$1"
    local name
    for name in "${@:2}"; do
        ln -s "$repo_root/$1/$name" "$test_dir/config/$1/$name"
    done
}
link services Notifications.qml notification_body.js notification_retention.js \
    notification_view.js AppSearch.qml Time.qml SystemSleep.qml SystemSleepParse.js
link modules/controlCenter notifications
link modules/notificationPopup PopupCards.qml
link modules/common Appearance.qml TooltipManager.qml functions
mapfile -t widgets < <(ls "$repo_root/modules/common/widgets" | grep -v CliphistImage)
link modules/common/widgets "${widgets[@]}"
ln -s "$fixture_dir/shell.qml" "$test_dir/config/shell.qml"

log="$test_dir/quickshell.log"
fail() {
    cat "$log"
    echo "$1"
    exit 1
}

HOME="$test_dir/home" XDG_CACHE_HOME="$test_dir/home/.cache" XDG_STATE_HOME="$test_dir/home/state" \
    XDG_RUNTIME_DIR="$test_dir/runtime" WAYLAND_DISPLAY= QT_QPA_PLATFORM=offscreen \
    timeout 45 dbus-run-session -- qs --no-color -p "$test_dir/config" >"$log" 2>&1 ||
    fail "The gesture fixture did not finish"

! grep -q 'CHECK .* FAILED$' "$log" || fail "A gesture check failed"
grep -q 'CHECK finished ok$' "$log" || fail "The gesture checks did not all run"
! grep -E '(modules|services)/' "$log" | grep -E 'TypeError|ReferenceError|Unable to assign|[Bb]inding loop' ||
    fail "The notification code raised an error"

echo "Notifications swipe, open, clear and undo"
