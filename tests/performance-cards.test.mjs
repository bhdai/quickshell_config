import assert from "node:assert/strict";
import path from "node:path";
import test from "node:test";

import { blocks, read } from "./qml-source.mjs";

const repoRoot = path.dirname(path.dirname(new URL(import.meta.url).pathname));
const dashboardDir = path.join(repoRoot, "modules", "dashboard");

const pane = read(dashboardDir, "PerformancePane.qml");
const card = read(dashboardDir, "PerformanceCard.qml");
const cpuCard = read(dashboardDir, "CpuCard.qml");
const memoryCard = read(dashboardDir, "MemoryCard.qml");
const networkCard = read(dashboardDir, "NetworkCard.qml");
const storageCard = read(dashboardDir, "StorageCard.qml");
const plot = read(dashboardDir, "TimeseriesPlot.qml");

// The pane is a fixed canvas divided between cards, so the rectangles live together in the
// metrics module, where they can be checked to add up.
test("a card is placed at the rectangle the metrics module names for it", () => {
    for (const [type, name] of [["CpuCard", "cpu"], ["MemoryCard", "memory"], ["NetworkCard", "network"], ["StorageCard", "storage"]]) {
        const [placement] = blocks(pane, type);

        assert.match(placement, new RegExp(`x: Metrics\\.PERFORMANCE_CARD\\.${name}\\.x`));
        assert.match(placement, new RegExp(`y: Metrics\\.PERFORMANCE_CARD\\.${name}\\.y`));
        assert.match(placement, new RegExp(`width: Metrics\\.PERFORMANCE_CARD\\.${name}\\.width`));
        assert.match(placement, new RegExp(`height: Metrics\\.PERFORMANCE_CARD\\.${name}\\.height`));
    }
});

test("the inner card is the dashboard's existing grammar", () => {
    assert.match(card, /color: Appearance\.colors\.colLayer1/);
    assert.match(card, /radius: Appearance\.rounding\.small/);
    assert.match(card, /anchors\.margins: Metrics\.PERFORMANCE_CARD_PAD/);

    const [symbol] = blocks(card, "MaterialSymbol");
    assert.match(symbol, /iconSize: 24/);
    assert.match(symbol, /fill: 1/);

    const [title] = blocks(card, "Text");
    assert.match(title, /font\.weight: Font\.DemiBold/);
});

test("the CPU card leads with the current aggregate usage", () => {
    assert.match(cpuCard, /symbol: "developer_board"/);
    assert.match(cpuCard, /text: Math\.round\(ResourceUsage\.cpuUsage \* 100\)/);
});

// 0°C on a machine with no readable sensor would be indistinguishable from a cold one.
test("an unavailable temperature is an em dash with no threshold beside it", () => {
    assert.match(cpuCard, /temperatureAvailable: ResourceUsage\.cpuTemperature !== null/);
    assert.match(cpuCard, /temperatureText: root\.temperatureAvailable \? `\$\{ResourceUsage\.cpuTemperature\}°C` : "—"/);
    assert.match(cpuCard, /criticalText: root\.temperatureAvailable && ResourceUsage\.cpuTemperatureCritical !== null \?/);

    const [criticalLine] = blocks(cpuCard, "Text").filter(text => text.includes("root.criticalText"));
    assert.match(criticalLine, /visible: root\.criticalText !== ""/);
});

// Degrees and percent share no scale, so a second line would make the vertical axis ambiguous.
test("temperature is a reading beside the plot rather than a series on it", () => {
    const [series] = blocks(cpuCard, "TimeseriesPlot");

    assert.match(series, /primaryRole: "cpuUsage"/);
    assert.doesNotMatch(series, /secondaryRole/);
    assert.doesNotMatch(series, /cpuTemperature/);
    assert.match(series, /maximum: 1\b/);
    assert.doesNotMatch(series, /ceilingLabel/);
});

test("the memory card leads with the RAM percentage against the capacity behind it", () => {
    assert.match(memoryCard, /symbol: "memory"/);
    assert.match(memoryCard, /text: Math\.round\(ResourceUsage\.memoryUsedPercentage \* 100\)/);
    assert.match(memoryCard, /ResourceUsage\.memoryUsedString.*ResourceUsage\.memoryTotalString/);
});

// Swap on its own card would leave the reader to line up two timelines.
test("swap is a second reading on the memory card", () => {
    assert.match(memoryCard, /ResourceUsage\.swapUsedString.*ResourceUsage\.swapTotalString/);

    const [series] = blocks(memoryCard, "TimeseriesPlot");
    assert.match(series, /primaryRole: "memoryUsedPercentage"/);
    assert.match(series, /secondaryRole: root\.swapConfigured \? "swapUsedPercentage" : ""/);
});

test("with no swap configured its reading and its series are both omitted", () => {
    assert.match(memoryCard, /readonly property bool swapConfigured: ResourceUsage\.swapTotal > 0/);

    const [reading] = blocks(memoryCard, "Column");
    assert.match(reading, /visible: root\.swapConfigured/);

    const [series] = blocks(memoryCard, "TimeseriesPlot");
    assert.match(series, /secondaryKey: root\.swapConfigured \? "Swap" : ""/);

    // The pane names the card's size, so it must not depend on whether swap exists.
    assert.doesNotMatch(memoryCard, /^\s*(width|height|implicitWidth|implicitHeight):/m);
});

test("RAM and swap share a fixed full-scale plot and their colours", () => {
    const [series] = blocks(memoryCard, "TimeseriesPlot");

    assert.match(series, /maximum: 1\b/);
    assert.doesNotMatch(series, /ceilingLabel/);
    assert.match(series, /primaryColor: Appearance\.colors\.colPrimary/);
    assert.match(series, /secondaryColor: Appearance\.colors\.colTertiary/);
    assert.match(series, /primaryKey: "RAM"/);
});

// Neither direction may be buried under the other or set in smaller type.
test("both directions are the network card's headline", () => {
    assert.match(networkCard, /symbol: "network_check"/);

    // One component used twice keeps the two directions at the same weight.
    const [download, upload] = blocks(networkCard, "DirectionReading");
    assert.match(download, /arrow: "arrow_downward"/);
    assert.match(download, /rate: ResourceUsage\.formatRate\(ResourceUsage\.downloadBytesPerSecond\)/);
    assert.match(download, /container: Appearance\.colors\.colPrimaryContainer/);
    assert.match(upload, /arrow: "arrow_upward"/);
    assert.match(upload, /rate: ResourceUsage\.formatRate\(ResourceUsage\.uploadBytesPerSecond\)/);
    assert.match(upload, /container: Appearance\.colors\.colTertiaryContainer/);
});

test("each direction is carried by a chip in its own colour role", () => {
    const [reading] = blocks(networkCard, "component DirectionReading: Row");
    const [chip] = blocks(reading, "Rectangle");

    assert.match(chip, /radius: Appearance\.rounding\.full/);
    assert.match(chip, /implicitWidth: root\.chipSize/);
    assert.match(chip, /color: reading\.container/);

    // The palette guarantees on-container against container is legible. The line colour on its
    // own container fill would depend on the wallpaper.
    const [glyph] = blocks(chip, "MaterialSymbol");
    assert.match(glyph, /color: reading\.onContainer/);
    assert.match(glyph, /fill: 1/);
});

// The card has two current readings, and a single-figure headline's size twice over would take
// the height off the plot.
test("the current rates are stated quietly enough to leave room for the plot", () => {
    const size = Number(/readonly property int rateSize: (\d+)/.exec(networkCard)[1]);
    assert.ok(size < 36, `current rate at ${size}px is the size of a single-figure headline`);

    const [reading] = blocks(networkCard, "component DirectionReading: Row");
    const [rate] = blocks(reading, "Text");
    assert.match(rate, /font\.pixelSize: root\.rateSize/);
    assert.match(rate, /font\.weight: Font\.DemiBold/);
    assert.match(rate, /color: Appearance\.colors\.colOnLayer2/);

    // A fixed column, so a rate that changes width every second does not shift the upload chip
    // beside it.
    assert.match(rate, /width: Math\.max\(implicitWidth, rateColumn\.width\)/);
    const [column] = blocks(networkCard, "TextMetrics");
    assert.match(column, /text: "1023\.9 KiB\/s"/);
    assert.match(column, /font\.pixelSize: root\.rateSize/);
});

test("each direction's peak is stated on the key of its line", () => {
    const [series] = blocks(networkCard, "TimeseriesPlot");

    assert.match(series, /primaryValue: ResourceUsage\.formatRate\(root\.downloadPeak\)/);
    assert.match(series, /secondaryValue: ResourceUsage\.formatRate\(root\.uploadPeak\)/);

    // Both peaks come from the same pass that chooses the shared scale, so the stated number
    // and the scale cannot disagree.
    const [update] = blocks(networkCard, "function updateWindow(): void");
    assert.match(update, /root\.downloadPeak = Ceiling\.peakRate\(download\)/);
    assert.match(update, /root\.uploadPeak = Ceiling\.peakRate\(upload\)/);
});

// Every other reading is about the last minute, so an unlabelled counter would be taken for one
// of those.
test("the counters since boot are named for their own window and kept quiet", () => {
    const [counters] = blocks(networkCard, "Column");

    assert.match(counters, /anchors\.right: parent\.right/);
    assert.match(counters, /text: "Since boot"/);
    assert.match(counters, /text: ResourceUsage\.formatBytes\(ResourceUsage\.downloadTotalBytes\)/);
    assert.match(counters, /text: ResourceUsage\.formatBytes\(ResourceUsage\.uploadTotalBytes\)/);

    const [counter] = blocks(networkCard, "component Counter: Text");
    assert.match(counter, /font\.pixelSize: Appearance\.font\.pixelSize\.small/);

    // Arrows come from the icon font because a body font may have no glyph for them.
    const [arrow] = blocks(networkCard, "component CounterArrow: MaterialSymbol");
    assert.match(arrow, /color: Appearance\.colors\.colSubtext/);
});

// The card reports three windows, and qualifying every number would bury the readings.
test("each window the card reports is named exactly once", () => {
    const shown = [...networkCard.matchAll(/^\s*(?:text|rate|value|primaryValue|secondaryValue|windowLabel):.*$/gm)]
        .flatMap(line => [...line[0].matchAll(/"([^"]*)"/g)].map(literal => literal[1]));

    assert.deepEqual(shown.filter(text => /peak/i.test(text)), ["Peaks · last 60 seconds"]);
    assert.deepEqual(shown.filter(text => /boot/i.test(text)), ["Since boot"]);
});

// An interface appearing or going away resets the counters. Substituting a zero until the next
// reading would draw a topology change as traffic stopping.
test("a rebaselining direction reads as an em dash without disturbing its history", () => {
    // The service publishes null for that direction and its own formatter turns null into an em
    // dash.
    assert.match(networkCard, /rate: ResourceUsage\.formatRate\(ResourceUsage\.downloadBytesPerSecond\)/);
    assert.doesNotMatch(networkCard, /\|\| 0|\?\? 0/);

    // The row it wrote is NaN, which breaks the line, so there is no reason to discard the
    // history.
    assert.doesNotMatch(networkCard, /clearHistory|history\.clear/);
    const [series] = blocks(networkCard, "TimeseriesPlot");
    assert.match(series, /primaryRole: "downloadBytesPerSecond"/);
    assert.match(series, /secondaryRole: "uploadBytesPerSecond"/);
});

// Throughput has no fixed capacity, so the scale follows the traffic. A rescale and a change in
// traffic draw the same movement, and stating the ceiling separates them.
test("both series share one damped ceiling, and the card says what it is", () => {
    assert.match(networkCard, /property real ceiling: Ceiling\.FLOOR_BYTES_PER_SECOND/);
    assert.match(networkCard, /Ceiling\.settleCeiling\(root\.ceiling, Ceiling\.ceilingTarget\(root\.downloadPeak, root\.uploadPeak\)\)/);

    const [series] = blocks(networkCard, "TimeseriesPlot");
    assert.match(series, /maximum: root\.ceiling/);
    assert.match(series, /ceilingLabel: ResourceUsage\.formatRate\(root\.ceiling\)/);

    const [connections] = blocks(networkCard, "Connections");
    assert.match(connections, /target: ResourceUsage/);
    assert.match(connections, /function onHistoryUpdated\(\): void \{\s*root\.updateWindow\(\);/);
});

test("the storage card states root occupancy as a gauge over a percentage", () => {
    assert.match(storageCard, /symbol: "hard_drive"/);
    assert.match(storageCard, /title: "Storage"/);
    assert.match(storageCard, /text: root\.occupancyKnown \? Math\.round\(root\.shownOccupancy \* 100\) : "—"/);
    assert.match(storageCard, /text: ResourceUsage\.formatBytes\(ResourceUsage\.diskUsedBytes\)/);
    assert.match(storageCard, /text: `of \$\{ResourceUsage\.formatBytes\(ResourceUsage\.diskTotalBytes\)\}`/);
});

// Disk usage moves on the scale of hours, so a timeseries would only draw a flat line.
test("the storage card carries no plot and no mount selector", () => {
    assert.doesNotMatch(storageCard, /TimeseriesPlot|PlotKey|ResourceUsage\.history/);
    assert.doesNotMatch(storageCard, /MouseArea|RippleButton|GroupButton|ComboBox|Repeater/);
});

// Named so the figure is not read as the machine's whole disk.
test("the filesystem the card reports on is named as root", () => {
    assert.match(storageCard, /text: "Root filesystem"/);
});

test("occupancy is drawn in the card's own colour against the room it has left", () => {
    const [track, active] = blocks(storageCard, "ShapePath");

    // The nearly-full state is pinned in `warning-state.test.mjs`.
    assert.match(active, /strokeColor: .*Appearance\.colors\.colSecondary\b/);
    assert.match(active, /sweepAngle: root\.arcs\.activeSweep/);
    assert.match(track, /strokeColor: Appearance\.colors\.colSecondaryContainer/);
    assert.match(track, /sweepAngle: root\.arcs\.trackSweep/);
    // Without Material 3's gap the pair reads as one ring in two colours.
    assert.match(track, /startAngle: root\.arcs\.trackStartAngle/);
    for (const path of [track, active])
        assert.match(path, /capStyle: ShapePath\.RoundCap/);

    const [stop] = blocks(storageCard, "Rectangle");
    assert.match(stop, /color: Appearance\.colors\.colSecondary\b/);
    assert.match(stop, /visible: root\.arcs\.stopVisible/);
});

test("the gauge's geometry comes from the pure module rather than the card", () => {
    assert.match(storageCard, /import "storage_gauge\.js" as Gauge/);
    // The round caps extend past each arc's end, so the geometry needs the stroke to leave a
    // visible break.
    assert.match(storageCard, /Gauge\.occupancyArcs\(root\.shownOccupancy, root\.gaugeRadius, root\.gaugeStroke\)/);
    assert.match(storageCard, /startAngle: Gauge\.START_ANGLE/);
    assert.doesNotMatch(storageCard, /270|135/);
});

// An overshooting curve would briefly report a fuller disk than the machine has.
test("the gauge sweeps up to its reading when the destination opens", () => {
    assert.match(storageCard, /property real revealed: 0/);
    assert.match(storageCard, /Component\.onCompleted: root\.revealed = 1/);
    assert.match(storageCard, /shownOccupancy: root\.occupancyKnown \? ResourceUsage\.diskUsedPercentage \* root\.revealed : 0/);

    const [reveal] = blocks(storageCard, "Behavior on revealed");
    assert.match(reveal, /easing\.bezierCurve: Appearance\.animation\.expressiveEffects/);
});

// Free space is not the total less the used, because a filesystem holds blocks in reserve.
test("the space left is stated as its own reading", () => {
    assert.match(storageCard, /text: `\$\{ResourceUsage\.formatBytes\(ResourceUsage\.diskAvailableBytes\)\} free`/);

    const referenced = [...new Set(storageCard.match(/ResourceUsage\.\w+/g))].sort();
    assert.deepEqual(referenced, [
        "ResourceUsage.diskAvailableBytes",
        "ResourceUsage.diskTotalBytes",
        "ResourceUsage.diskUsedBytes",
        "ResourceUsage.diskUsedPercentage",
        "ResourceUsage.formatBytes"
    ]);
});

test("a moving ceiling is stated where it does not compete with the lines", () => {
    const [label] = blocks(plot, "Text").filter(text => text.includes("root.ceilingLabel"));

    assert.match(label, /anchors\.top: parent\.top/);
    assert.match(label, /anchors\.right: parent\.right/);
    assert.match(label, /font\.pixelSize: Appearance\.font\.pixelSize\.smallest/);
    assert.match(label, /color: Appearance\.colors\.colSubtext/);
    // A plot with a fixed 100% ceiling has nothing to state.
    assert.match(label, /visible: !root\.collecting && root\.ceilingLabel !== ""/);
});

// Pinned as an exact set so that readings are added to the card deliberately.
test("the network card reads current rates, their history, and the boot counters", () => {
    const referenced = [...new Set(networkCard.match(/ResourceUsage\.\w+/g))].sort();

    assert.deepEqual(referenced, [
        "ResourceUsage.downloadBytesPerSecond",
        "ResourceUsage.downloadTotalBytes",
        "ResourceUsage.formatBytes",
        "ResourceUsage.formatRate",
        "ResourceUsage.history",
        "ResourceUsage.uploadBytesPerSecond",
        "ResourceUsage.uploadTotalBytes"
    ]);
});

test("download and upload keep one colour between their line and their key", () => {
    const [series] = blocks(networkCard, "TimeseriesPlot");

    assert.match(series, /primaryColor: Appearance\.colors\.colPrimary/);
    assert.match(series, /secondaryColor: Appearance\.colors\.colTertiary/);
    assert.match(series, /primaryKey: "Download"/);
    assert.match(series, /secondaryKey: "Upload"/);
});

// The ring rolls at capacity, so its count stops changing while its contents do not. Only this
// signal says a sample has arrived.
test("the plot rebuilds on a new sample and not on a clock", () => {
    const [connections] = blocks(plot, "Connections");

    assert.match(connections, /target: ResourceUsage/);
    assert.match(connections, /function onHistoryUpdated\(\): void \{\s*root\.rebuild\(\);/);
    assert.doesNotMatch(plot, /Timer\s*\{|FrameAnimation|NumberAnimation/);
});

test("the plot draws nothing until there are two samples to draw a line between", () => {
    assert.match(plot, /readonly property bool collecting: ResourceUsage\.history\.count < Plot\.MIN_SAMPLES/);

    const [message] = blocks(plot, "Text").filter(text => text.includes("Collecting"));
    assert.match(message, /text: "Collecting 60-second history…"/);
    assert.match(message, /visible: root\.collecting/);

    const [shape] = blocks(plot, "Shape");
    assert.match(shape, /visible: !root\.collecting/);
});

// A renderer that inferred its own scale would leave a rise in the line meaning either more of
// the metric or less headroom.
test("the plot never infers its own vertical scale", () => {
    assert.match(plot, /property real maximum: 1/);
    assert.doesNotMatch(plot, /Math\.max\(\.\.\./);

    const [rebuild] = blocks(plot, "function rebuild(): void");
    assert.match(rebuild, /Plot\.seriesSegments\(root\.readSeries\(root\.primaryRole\), root\.maximum,/);
});

// Two filled series would hide each other where they cross, so the secondary is told apart by
// its stroke.
test("the primary series is always filled and the secondary never is", () => {
    assert.doesNotMatch(plot, /property bool filled/);

    const [rebuild] = blocks(plot, "function rebuild(): void");
    assert.match(rebuild, /root\.primaryAreas = root\.polylines\(segments\.map\(segment => Plot\.areaPolygon\(/);
    assert.doesNotMatch(rebuild, /secondaryAreas/);
});

// A bare stroke beside a filled one reads as a line that failed to draw, and round caps would
// close the gaps in the dashes.
test("the secondary line is dashed and flat-capped, and its key says so", () => {
    const [area, primary, secondary] = blocks(plot, "ShapePath");

    assert.doesNotMatch(area, /strokeStyle/);
    assert.doesNotMatch(primary, /strokeStyle/);
    assert.match(secondary, /strokeStyle: ShapePath\.DashLine/);
    assert.match(secondary, /dashPattern: \[4, 3\]/);
    assert.match(secondary, /capStyle: ShapePath\.FlatCap/);
    assert.match(primary, /capStyle: ShapePath\.RoundCap/);

    assert.deepEqual([primary, secondary].map(path => /strokeWidth: (\S+)/.exec(path)[1]), ["root.strokeWidth", "root.strokeWidth"]);

    const keys = blocks(plot, "PlotKey");
    assert.deepEqual(keys.map(key => /dashed: true/.test(key)), [false, true]);
});

// A key in the card's foreground colour would need a legend of its own.
test("the plot states the window it covers and names its lines in their own colours", () => {
    assert.match(plot, /property string windowLabel: "Last 60 seconds"/);
    assert.match(plot, /text: root\.windowLabel/);

    const keys = blocks(plot, "PlotKey");
    assert.deepEqual(keys.map(key => /color: (root\.\w+)/.exec(key)[1]), ["root.primaryColor", "root.secondaryColor"]);
    assert.deepEqual(keys.map(key => /value: (root\.\w+)/.exec(key)[1]), ["root.primaryValue", "root.secondaryValue"]);
});

// The legend states the window once, so keys do not repeat it.
test("a key may carry a value, and the legend is what dates it", () => {
    const plotKey = read(dashboardDir, "PlotKey.qml");

    assert.match(plotKey, /property alias value: valueLabel\.text/);
    const [valueLabel] = blocks(plotKey, "Text").filter(text => text.includes("id: valueLabel"));
    assert.match(valueLabel, /visible: valueLabel\.text !== ""/);
    assert.match(valueLabel, /font\.weight: Font\.DemiBold/);
});
