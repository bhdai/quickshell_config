#!/usr/bin/env bash

# Each dashboard destination has a fixed size, which an extra calendar row, a longer condition
# string or a stretched wallpaper cell would break. This renders the real card and measures it
# on both tabs.

set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fixture_dir="$repo_root/tests/fixtures/dashboard-geometry"
test_dir="$(mktemp -d)"
qs_bin="$(command -v qs)"
trap 'rm -rf "$test_dir"' EXIT

mkdir -p "$test_dir/config/modules/dashboard" "$test_dir/config/services" \
    "$test_dir/full-library" "$test_dir/sparse-library" "$test_dir/empty-library"

# An `import qs.<dir>` compiles every file in that directory. Dashboard.qml is left out because
# its layer-shell window cannot be built without a Wayland session.
ln -s "$repo_root/modules/common" "$test_dir/config/modules/common"
ln -s "$repo_root/assets" "$test_dir/config/assets"
for file in DashboardCard.qml DashTabBar.qml DashboardPane.qml CalendarCard.qml WeatherHeader.qml WeatherTiles.qml WeatherTile.qml HumidityWave.qml SunPath.qml WallpaperPane.qml WallpaperTile.qml PerformancePane.qml PerformanceCard.qml CpuCard.qml MemoryCard.qml NetworkCard.qml StorageCard.qml TimeseriesPlot.qml PlotKey.qml calendar_layout.js dashboard_metrics.js weather_tile_geometry.js timeseries_plot.js network_ceiling.js storage_gauge.js warning_state.js; do
    ln -s "$repo_root/modules/dashboard/$file" "$test_dir/config/modules/dashboard/$file"
done
ln -s "$repo_root/services/Weather.qml" "$test_dir/config/services/Weather.qml"
ln -s "$repo_root/services/weather_format.js" "$test_dir/config/services/weather_format.js"
ln -s "$repo_root/services/Time.qml" "$test_dir/config/services/Time.qml"
# Time.qml throws on load without SystemSleep.
ln -s "$repo_root/services/SystemSleep.qml" "$test_dir/config/services/SystemSleep.qml"
ln -s "$repo_root/services/SystemSleepParse.js" "$test_dir/config/services/SystemSleepParse.js"
ln -s "$repo_root/services/Wallpaper.qml" "$test_dir/config/services/Wallpaper.qml"
ln -s "$repo_root/services/WallpaperLogic.js" "$test_dir/config/services/WallpaperLogic.js"
ln -s "$repo_root/services/ResourceUsage.qml" "$test_dir/config/services/ResourceUsage.qml"
ln -s "$repo_root/services/ResourceUsageParse.js" "$test_dir/config/services/ResourceUsageParse.js"
ln -s "$repo_root/services/cpu_temperature.js" "$test_dir/config/services/cpu_temperature.js"
ln -s "$fixture_dir/shell.qml" "$test_dir/config/shell.qml"

printf '%s' 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=' \
    | base64 -d >"$test_dir/pixel.png"
# More than the sixteen the pane can show, so the grid has to scroll.
for index in $(seq -w 1 20); do
    cp "$test_dir/pixel.png" "$test_dir/full-library/$index.png"
done
cp "$test_dir/pixel.png" "$test_dir/sparse-library/a.png"
cp "$test_dir/pixel.png" "$test_dir/sparse-library/b.png"

results=""

run_case() {
    local scenario="$1"
    local wallpaper="${2:-}"
    local state_dir="$test_dir/state-$scenario"
    local runtime_dir="$test_dir/runtime-$scenario"
    local log="$test_dir/$scenario.log"

    mkdir -p "$state_dir/quickshell/user" "$runtime_dir"
    chmod 700 "$runtime_dir"
    printf '{"wallpaper":"%s","monitorWallpapers":{},"library":"%s"}\n' \
        "$wallpaper" "$test_dir/$scenario-library" >"$state_dir/quickshell/user/wallpaper.json"

    # Timed out because a measurement that throws never reaches Qt.quit().
    if ! QT_QPA_PLATFORM=offscreen \
        WAYLAND_DISPLAY= \
        XDG_RUNTIME_DIR="$runtime_dir" \
        XDG_STATE_HOME="$state_dir" \
        timeout 20 "$qs_bin" --no-color -p "$test_dir/config" >"$log" 2>&1; then
        cat "$log"
        echo "The dashboard did not load in scenario: $scenario"
        exit 1
    fi

    # A binding that throws still lets the measurement log, so errors have to be looked for. The
    # IPC socket is excluded because quickshell fails to bind it when the runtime path is long.
    # The weather fetch only warns that it has no network here.
    if grep -v 'quickshell\.ipc' "$log" | grep -qE 'ERROR|TypeError|ReferenceError|Unable to assign'; then
        cat "$log"
        echo "The dashboard loaded with errors in scenario: $scenario"
        exit 1
    fi

    if ! results="$(grep -o 'DASHBOARD .*\|TABS .*\|GRID .*' "$log")"; then
        cat "$log"
        echo "The dashboard never finished constructing in scenario: $scenario"
        exit 1
    fi
}

expect() {
    local scenario="$1"
    shift
    for expected in "$@"; do
        if ! grep -qF "$expected" <<<"$results"; then
            echo "$results"
            echo "The dashboard does not match the accepted geometry in $scenario: expected $expected"
            exit 1
        fi
    done
}

run_case full "$test_dir/full-library/03.png"

# A 72px band over a 348px body, which holds a 332px calendar and a 528px column of square
# tiles, three abreast.
expect full \
    "card=896x524" \
    "pane=872x428" \
    "band=872x72" \
    "calendar=0,80 332x348" \
    "tiles=344,80 528x348" \
    "tilecount=6 tilesizes=168x168" \
    "cells=42 rows=6" \
    "today=28@0" \
    "cellwidths=44"

# Nothing between the date and the reading keeps them apart, so an overlap shows as a gap at or
# below zero.
bandgap="$(grep -o 'bandgap=-\?[0-9]*' <<<"$results" | head -1 | cut -d= -f2)"
if ((bandgap < 24)); then
    echo "$results"
    echo "The weather band has no room between its date and its reading: bandgap=$bandgap"
    exit 1
fi

# Cells left to fill keep their own implicit width and split only the leftover, so one-digit
# days, two-digit days and weekday labels would drift out of line.
columns="$(grep -o 'columns=[0-9,]*' <<<"$results" | head -1 | cut -d= -f2)"
headings="$(grep -o 'headings=[0-9,]*' <<<"$results" | head -1 | cut -d= -f2)"
if [[ "$columns" != "$headings" ]]; then
    echo "$results"
    echo "The day columns do not line up under the weekday headings:"
    echo "  columns  $columns"
    echo "  headings $headings"
    exit 1
fi

# The calendar has to fit the 348px body without being compressed; 4px of margin on the Today
# row is enough to exceed it. The exact height depends on font metrics, so only a ceiling is
# checked, plus a loose floor that catches a missing row.
for natural in $(grep -o 'natural=[0-9.]*' <<<"$results" | cut -d= -f2); do
    if ! awk -v n="$natural" 'BEGIN { exit !(n <= 348 && n > 330) }'; then
        echo "$results"
        echo "The calendar column does not fit its 348px body: natural=$natural"
        exit 1
    fi
done

if ! grep -qF "navigated=896x524,896x524,896x524 today=28@1" <<<"$results"; then
    echo "$results"
    echo "The dashboard resized while navigating months"
    exit 1
fi

if [[ "$(grep -o 'natural=[0-9.]*' <<<"$results" | sort -u | wc -l)" != 1 ]]; then
    echo "$results"
    echo "The calendar column changed height while navigating months"
    exit 1
fi

# 64px is M3's height for a two-line tab.
expect full \
    "TABS height=64 widths=436,436" \
    "TABS height=64 widths=338,338"

# A 24px icon over a 15px label measures 49, and 6px above and below plus the 3px indicator lane
# make the 64px bar. The content is centred, so font metrics that drifted would change that
# padding silently.
for lines in $(grep -o 'lines=[0-9]*' <<<"$results" | cut -d= -f2); do
    if ((lines < 45 || lines > 53)); then
        echo "$results"
        echo "The tab's two lines no longer fit the 6px above and below that make the bar 64: lines=$lines"
        exit 1
    fi
done

# The indicator has to hug the wider of a tab's two lines rather than the cell. The widths come
# from font metrics, so the two measurements are compared. Both tabs are checked because an
# indicator bound to the first cell would look correct on Dashboard.
indicators=()
while read -r indicator active; do
    indicators+=("$indicator")
    if [[ "${indicator%@*}" != "$active" ]]; then
        echo "$results"
        echo "The tab indicator is not on its label: indicator=${indicator%@*} label=$active"
        exit 1
    fi
    if [[ "${indicator##*@}" != 3 ]]; then
        echo "$results"
        echo "The tab indicator is not 3px tall: $indicator"
        exit 1
    fi
done < <(grep -o 'indicator=[^ ]* active=[^ ]*' <<<"$results" | sed 's/indicator=//; s/ active=/ /')

if [[ "${#indicators[@]}" != 2 || "${indicators[0]}" == "${indicators[1]}" ]]; then
    echo "$results"
    echo "The tab indicator did not move with the active tab: ${indicators[*]}"
    exit 1
fi

# Four 160x100 cells to a row and four rows visible, with the rest of the library scrolling.
expect full \
    "GRID card=700x520 pane=676x424" \
    "viewport=676x424 content=532" \
    "tiles=20 sizes=160x100" \
    "columns=0,172,344,516" \
    "rows=0,108,216,324,432" \
    "applied=1:$test_dir/full-library/03.png" \
    "empty=false"

# The applied wallpaper is outside the library, which is supported: no tile is synthesized for
# it, and no cell stretches to fill the half-empty row.
run_case sparse "$test_dir/pixel.png"

expect sparse \
    "GRID card=700x520 pane=676x424" \
    "viewport=676x424 content=100" \
    "tiles=2 sizes=160x100" \
    "columns=0,172" \
    "rows=0" \
    "applied=0:" \
    "empty=false"

run_case empty

# The message has to name the directory searched and the formats that count.
expect empty \
    "GRID card=700x520 pane=676x424" \
    "tiles=0" \
    "empty=true" \
    "$test_dir/empty-library" \
    '*.jpg, *.jpeg, *.png, *.bmp'

echo "The dashboard holds each destination's geometry across month navigation and both tabs"
