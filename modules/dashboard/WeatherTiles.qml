import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "dashboard_metrics.js" as Metrics
import "weather_tile_geometry.js" as TileGeometry
import "../../services/weather_format.js" as WeatherFormat

GridLayout {
    id: root

    columns: 3
    columnSpacing: Metrics.COL_GAP
    rowSpacing: Metrics.COL_GAP

    WeatherTile {
        Layout.fillWidth: true
        Layout.fillHeight: true
        symbol: "device_thermostat"
        label: "Feels like"
        // The degree sign is part of the figure, because in the small unit slot it reads as a
        // full stop.
        figure: WeatherFormat.formatTemperature(Weather.apparentTemperature) + "°"
        unit: ""
        caption: WeatherFormat.apparentCaption(Weather.apparentTemperature, Weather.temperature)
    }

    WeatherTile {
        Layout.fillWidth: true
        Layout.fillHeight: true
        symbol: "water_drop"
        label: "Humidity"
        figure: WeatherFormat.formatPercent(Weather.humidity) + "%"
        unit: ""
        // The dew point below takes the caption's place.
        caption: ""

        backdrop: HumidityWave {
            anchors.fill: parent
            cornerRadius: Appearance.rounding.small
            color: Appearance.colors.colSecondaryContainer
            level: Weather.hasData ? TileGeometry.waterLevel(Weather.humidity) : 0
        }

        // Dew point, because relative humidity alone does not say how much water is in the air.
        Row {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            spacing: 5
            visible: Weather.hasData

            Rectangle {
                width: Math.max(dewPoint.implicitWidth, dewPoint.implicitHeight) + 6
                height: width
                radius: width / 2
                color: Appearance.colors.colTertiaryContainer
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    id: dewPoint
                    anchors.centerIn: parent
                    text: WeatherFormat.formatTemperature(Weather.dewPoint) + "°"
                    font.family: Appearance.font.family.main
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colOnTertiaryContainer
                }
            }

            Text {
                text: "Dew point"
                anchors.verticalCenter: parent.verticalCenter
                font.family: Appearance.font.family.main
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colOnLayer1
            }
        }
    }

    WeatherTile {
        Layout.fillWidth: true
        Layout.fillHeight: true
        symbol: "air"
        label: "Wind"
        figure: WeatherFormat.formatSpeed(Weather.windSpeed)
        unit: "km/h"
        caption: WeatherFormat.windCaption(Weather.windDirection)

        Item {
            anchors.right: parent.right
            anchors.top: parent.top
            width: 40
            height: 40
            visible: Weather.hasData

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: Appearance.colors.colOutlineVariant
            }

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                // The bearing the wind comes from. The needle is symmetric, so it shows only
                // the axis and the caption gives the direction.
                rotation: Weather.windDirection
                ShapePath {
                    strokeWidth: 3
                    strokeColor: Appearance.colors.colPrimary
                    capStyle: ShapePath.RoundCap
                    fillColor: "transparent"
                    startX: 20
                    startY: 8
                    PathLine {
                        x: 20
                        y: 32
                    }
                }
            }
        }
    }

    WeatherTile {
        Layout.fillWidth: true
        Layout.fillHeight: true
        symbol: "rainy"
        label: "Rain"
        figure: WeatherFormat.formatPrecipitation(Weather.precipitationSum)
        unit: "mm"
        caption: WeatherFormat.precipitationCaption(Weather.precipitationProbability)
    }

    WeatherTile {
        Layout.fillWidth: true
        Layout.fillHeight: true
        symbol: "wb_sunny"
        label: "UV index"
        figure: WeatherFormat.formatIndex(Weather.uvIndex)
        unit: ""
        caption: WeatherFormat.describeUv(Weather.uvIndex)

        // One dot for each WHO exposure band.
        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 2
            spacing: 4
            visible: Weather.hasData

            Repeater {
                model: 5
                delegate: Rectangle {
                    required property int index
                    width: 9
                    height: 9
                    radius: 4.5
                    color: index < WeatherFormat.uvSteps(Weather.uvIndex) ? Appearance.colors.colPrimary : Appearance.colors.colOutlineVariant
                }
            }
        }
    }

    WeatherTile {
        Layout.fillWidth: true
        Layout.fillHeight: true
        symbol: "wb_twilight"
        label: "Sun"
        figure: ""
        unit: ""
        // The sunrise and sunset times below take the caption's place.
        caption: ""

        backdrop: SunPath {
            anchors.fill: parent
            cornerRadius: Appearance.rounding.small
            progress: TileGeometry.sunTrack(Time.date, Weather.sunrise, Weather.sunset)
            visible: Weather.hasData
        }

        Column {
            id: times
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            spacing: 1
            visible: Weather.hasData

            // Bolder than a caption because these sit over the terrain.
            Repeater {
                model: [
                    {
                        symbol: "wb_sunny",
                        time: WeatherFormat.formatClock(Weather.sunrise)
                    },
                    {
                        symbol: "wb_twilight",
                        time: WeatherFormat.formatClock(Weather.sunset)
                    }
                ]

                delegate: Row {
                    required property var modelData
                    spacing: 4

                    MaterialSymbol {
                        text: parent.modelData.symbol
                        iconSize: 20
                        fill: 1
                        color: Appearance.colors.colOnLayer2
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: parent.modelData.time
                        font.family: Appearance.font.family.main
                        font.pixelSize: Appearance.font.pixelSize.normal
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colOnLayer2
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }
    }
}
