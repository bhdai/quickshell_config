#!/usr/bin/env bash

# The control center's bottom container must be as tall as the panel showing in it. A container
# that hands every panel the leftover space also looks plausible, so this measures the real
# content as the panel changes.

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fixture_dir="$repo_root/tests/fixtures/control-center-panel-sizing"
test_dir="$(mktemp -d)"
qs_bin="$(command -v qs)"
trap 'rm -rf "$test_dir"' EXIT

mkdir -p "$test_dir/config"

ln -s "$repo_root/assets" "$test_dir/config/assets"
ln -s "$repo_root/modules" "$test_dir/config/modules"
ln -s "$repo_root/services" "$test_dir/config/services"
ln -s "$fixture_dir/shell.qml" "$test_dir/config/shell.qml"

log="$test_dir/quickshell.log"

# Runs against the ambient Wayland session because the card holds the idle inhibitor, whose
# service raises a layer surface. In CI that is the headless sway session from smoke.yml. The
# timeout is there because a measurement that throws never reaches Qt.quit().
if ! timeout 30 "$qs_bin" --no-color -p "$test_dir/config" >"$log" 2>&1; then
    cat "$log"
    echo "The control center did not load"
    exit 1
fi

# Qt reports nested layouts that size each other only as a warning, and still draws something
# plausible.
if grep -q "Qt Quick Layouts: Detected recursive rearrange" "$log"; then
    cat "$log"
    echo "The control center triggered a recursive layout rearrange"
    exit 1
fi

# Quickshell fails to bind its IPC socket when the runtime path is long, which is not a defect
# here.
if grep -v 'quickshell\.ipc' "$log" | grep -qE 'TypeError|ReferenceError|Unable to assign|binding loop'; then
    cat "$log"
    echo "The control center loaded with errors"
    exit 1
fi

if ! results="$(grep -o 'CC .*\|OPEN .*' "$log")"; then
    cat "$log"
    echo "The control center never finished constructing"
    exit 1
fi

if grep -q '^CC stuck' <<<"$results"; then
    echo "$results"
    echo "A panel's height never stopped changing"
    exit 1
fi

field() {
    grep -o "^CC $1 .*" <<<"$results" | grep -o " $2=[0-9-]*" | cut -d= -f2 | tr -d ' '
}

for state in notifications wifi bluetooth closed; do
    slot="$(field "$state" slot)"
    asked="$(field "$state" asked)"
    if [[ -z "$slot" || -z "$asked" ]]; then
        echo "$results"
        echo "The control center never reported state: $state"
        exit 1
    fi
    if [[ "$slot" != "$asked" ]]; then
        echo "$results"
        echo "The container did not take the panel's height in $state: slot=$slot asked=$asked"
        exit 1
    fi
done

# The window's input mask is cut from this item, so height claimed by an empty list would
# swallow clicks on the desktop behind it. Conditional because a running desktop usually holds
# notifications.
for state in notifications closed; do
    if [[ "$(field "$state" notifications)" == 0 && "$(field "$state" slot)" != 0 ]]; then
        echo "$results"
        echo "An empty notification list still claimed height in $state: $(field "$state" slot)"
        exit 1
    fi
done

# These are not sized to their content: a scan is live, so the panel would resize under the
# pointer as access points came and went.
for state in wifi bluetooth; do
    if [[ "$(field "$state" slot)" != "$(field "$state" max)" ]]; then
        echo "$results"
        echo "The $state panel is not fixed at the space the card leaves:" \
            "slot=$(field "$state" slot) max=$(field "$state" max)"
        exit 1
    fi
done

distinct() {
    local key="$1" state
    for state in notifications wifi bluetooth closed; do
        field "$state" "$key"
    done | sort -u | wc -l
}

# A panel only grows downward: a card that shrank to make room, or a container that grew up into
# it, fails here.
for key in cardy card top; do
    if [[ "$(distinct "$key")" != 1 ]]; then
        echo "$results"
        echo "The control center's $key moved between panels"
        exit 1
    fi
done

# The container starts from a Loader with no item, so without a guard the panel unrolls from
# zero every time the control center opens.
read -r opened settled < <(grep -o '^OPEN got=[0-9-]* asked=[0-9-]*' <<<"$results" | sed 's/OPEN got=//; s/ asked=/ /')
if [[ -z "$opened" || "$opened" != "$settled" ]]; then
    echo "$results"
    echo "The panel animated into place on open: first frame got=$opened asked=$settled"
    exit 1
fi

# If the bottom edge never moved, none of the checks above were exercised.
if [[ "$(distinct slot)" == 1 ]]; then
    echo "$results"
    echo "Every panel got the same height, so nothing above was exercised"
    exit 1
fi

echo "The control center grows downward from a fixed card"
