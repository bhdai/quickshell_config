import QtQuick
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import "network_ceiling.js" as Ceiling

/**
 * Download and upload rates, with their peaks over the plotted minute and their totals since
 * boot. Each direction's chip is in the container tone of its line's colour.
 */
PerformanceCard {
    id: root

    readonly property int rateSize: 20
    readonly property int chipSize: 30

    // Shared by both series so that the lines can be compared.
    property real ceiling: Ceiling.FLOOR_BYTES_PER_SECOND
    // The fastest reading in the plotted window, or null if there was none.
    property var downloadPeak: null
    property var uploadPeak: null

    // One pass computes both peaks and the scale, so the keys and the plot cannot disagree.
    function updateWindow(): void {
        const download = [];
        const upload = [];
        for (let index = 0; index < ResourceUsage.history.count; index++) {
            const row = ResourceUsage.history.get(index);
            download.push(row.downloadBytesPerSecond);
            upload.push(row.uploadBytesPerSecond);
        }

        root.downloadPeak = Ceiling.peakRate(download);
        root.uploadPeak = Ceiling.peakRate(upload);
        root.ceiling = Ceiling.settleCeiling(root.ceiling, Ceiling.ceilingTarget(root.downloadPeak, root.uploadPeak));
    }

    // Uses the container and on-container roles because that pair stays legible on any
    // generated palette, which the line colour on its own fill would not.
    component DirectionReading: Row {
        id: reading

        required property string arrow
        required property string rate
        required property color container
        required property color onContainer

        spacing: 10

        Rectangle {
            implicitWidth: root.chipSize
            implicitHeight: root.chipSize
            radius: Appearance.rounding.full
            color: reading.container
            anchors.verticalCenter: parent.verticalCenter

            MaterialSymbol {
                anchors.centerIn: parent
                text: reading.arrow
                iconSize: 18
                fill: 1
                color: reading.onContainer
            }
        }

        Text {
            // Held at the widest possible rate, so that the upload chip does not move when the
            // download rate changes width.
            width: Math.max(implicitWidth, rateColumn.width)
            text: reading.rate
            font.family: Appearance.font.family.main
            font.pixelSize: root.rateSize
            font.weight: Font.DemiBold
            color: Appearance.colors.colOnLayer2
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    component CounterArrow: MaterialSymbol {
        iconSize: Appearance.font.pixelSize.small
        color: Appearance.colors.colSubtext
        anchors.verticalCenter: parent.verticalCenter
    }

    component Counter: Text {
        font.family: Appearance.font.family.main
        font.pixelSize: Appearance.font.pixelSize.small
        color: Appearance.colors.colOnLayer2
        anchors.verticalCenter: parent.verticalCenter
    }

    symbol: "network_check"
    title: "Network"

    // The widest string formatRate() produces.
    TextMetrics {
        id: rateColumn

        font.family: Appearance.font.family.main
        font.pixelSize: root.rateSize
        font.weight: Font.DemiBold
        text: "1023.9 KiB/s"
    }

    // The pane is unloaded when hidden, so the scale starts from the floor on every visit.
    Component.onCompleted: root.updateWindow()

    Connections {
        target: ResourceUsage

        function onHistoryUpdated(): void {
            root.updateWindow();
        }
    }

    Item {
        id: headline

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        implicitHeight: Math.max(rates.implicitHeight, counters.implicitHeight)

        Row {
            id: rates

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 24

            DirectionReading {
                arrow: "arrow_downward"
                rate: ResourceUsage.formatRate(ResourceUsage.downloadBytesPerSecond)
                container: Appearance.colors.colPrimaryContainer
                onContainer: Appearance.colors.colOnPrimaryContainer
            }

            DirectionReading {
                arrow: "arrow_upward"
                rate: ResourceUsage.formatRate(ResourceUsage.uploadBytesPerSecond)
                container: Appearance.colors.colTertiaryContainer
                onContainer: Appearance.colors.colOnTertiaryContainer
            }
        }

        Column {
            id: counters

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                text: "Since boot"
                font.family: Appearance.font.family.main
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colSubtext
                anchors.right: parent.right
            }

            // Icon glyphs, because the body font may have no arrows.
            Row {
                anchors.right: parent.right
                spacing: 4

                CounterArrow {
                    text: "arrow_downward"
                }

                Counter {
                    text: ResourceUsage.formatBytes(ResourceUsage.downloadTotalBytes)
                    rightPadding: 10
                }

                CounterArrow {
                    text: "arrow_upward"
                }

                Counter {
                    text: ResourceUsage.formatBytes(ResourceUsage.uploadTotalBytes)
                }
            }
        }
    }

    TimeseriesPlot {
        anchors.top: headline.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        primaryRole: "downloadBytesPerSecond"
        primaryKey: "Download"
        primaryColor: Appearance.colors.colPrimary
        secondaryRole: "uploadBytesPerSecond"
        secondaryKey: "Upload"
        secondaryColor: Appearance.colors.colTertiary
        primaryValue: ResourceUsage.formatRate(root.downloadPeak)
        secondaryValue: ResourceUsage.formatRate(root.uploadPeak)
        windowLabel: "Peaks · last 60 seconds"
        maximum: root.ceiling
        ceilingLabel: ResourceUsage.formatRate(root.ceiling)
    }
}
