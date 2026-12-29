#!/usr/bin/env bash

# Runs the notification service as the server of a private session bus with its own HOME, so
# neither the desktop's notifications nor its stored history is touched.

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fixture_dir="$repo_root/tests/fixtures/notification-lifetime"
test_dir="$(mktemp -d)"
server_pid=
trap '[[ -z "$server_pid" ]] || kill "$server_pid" 2>/dev/null || true; rm -rf "$test_dir"' EXIT

mkdir -p "$test_dir/config" "$test_dir/home/.cache/notifications" "$test_dir/www"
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
    notification_view.js AppSearch.qml \
    Time.qml SystemSleep.qml SystemSleepParse.js
link modules/controlCenter notifications
link modules/notificationPopup PopupCards.qml
link modules/common Appearance.qml TooltipManager.qml functions
mapfile -t widgets < <(ls "$repo_root/modules/common/widgets" | grep -v CliphistImage)
link modules/common/widgets "${widgets[@]}"
ln -s "$fixture_dir/shell.qml" "$test_dir/config/shell.qml"
history="$test_dir/home/.cache/notifications/notifications.json"
printf '[{"notificationId": 1' >"$history"

python3 -u -m http.server 0 --bind 127.0.0.1 --directory "$test_dir/www" >"$test_dir/http.log" 2>&1 &
server_pid=$!
for _ in {1..50}; do
    port="$(grep -oP 'port \K[0-9]+' "$test_dir/http.log" || true)"
    [[ -z "$port" ]] || break
    sleep 0.1
done

log="$test_dir/quickshell.log"
fail() {
    cat "$log" "$test_dir/http.log"
    echo "$1"
    exit 1
}

HOME="$test_dir/home" XDG_CACHE_HOME="$test_dir/home/.cache" XDG_STATE_HOME="$test_dir/home/state" \
    XDG_RUNTIME_DIR="$test_dir/runtime" WAYLAND_DISPLAY= QT_QPA_PLATFORM=offscreen IMAGE_PORT="$port" \
    timeout 30 dbus-run-session -- qs --no-color -p "$test_dir/config" >"$log" 2>&1 ||
    fail "The notification fixture did not finish"

[[ "$(grep -c 'CHECK .* ok$' "$log")" == 12 ]] || fail "A notification check failed"
! grep -q 'GET ' "$test_dir/http.log" || fail "A notification made the shell fetch an image"
! grep -E 'otification' "$log" | grep -E 'TypeError|ReferenceError' || fail "The notification code raised an error"
[[ "$(tr -d '[:space:]' <"$history")" == "[]" ]] || fail "The history file was not rewritten"

echo "Notifications leave no wrapper behind and fetch no images"
