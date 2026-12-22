import QtQuick
import "dashboard_metrics.js" as Metrics

Item {
    id: root

    // Lets the geometry fixture in tests/ change month.
    property alias monthShift: calendar.monthShift
    // Read by the same fixture.
    readonly property Item band: header
    readonly property Item calendarColumn: calendar
    readonly property Item tileColumn: tiles

    implicitWidth: Metrics.CANVAS.dashboard.width
    implicitHeight: Metrics.CANVAS.dashboard.height

    WeatherHeader {
        id: header
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Metrics.HEADER_H
    }

    CalendarCard {
        id: calendar
        anchors.top: header.bottom
        anchors.topMargin: Metrics.GAP
        anchors.left: parent.left
        width: Metrics.CALENDAR_COL_W
        height: Metrics.BODY_H
    }

    WeatherTiles {
        id: tiles
        anchors.top: header.bottom
        anchors.topMargin: Metrics.GAP
        anchors.right: parent.right
        width: Metrics.TILE_COL_W
        height: Metrics.BODY_H
    }
}
