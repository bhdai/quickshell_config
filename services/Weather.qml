pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "weather_format.js" as WeatherFormat

/**
 * Values are plain numbers and dates; weather_format.js adds the units and wording. A failed
 * fetch leaves the last good readings in place.
 */
Singleton {
    id: root

    // Hanoi. Edit these two numbers to move the shell; there is deliberately no setting for them.
    // `timezone=auto` in the request follows these coordinates rather than the machine's clock, so
    // sunrise, sunset and the day/night flag stay correct for this place.
    readonly property real latitude: 21.0285
    readonly property real longitude: 105.8042

    // False until the first successful fetch, then true for good.
    property bool hasData: false

    property real temperature: NaN
    property real apparentTemperature: NaN
    property real humidity: NaN
    property real dewPoint: NaN
    property int weatherCode: -1
    property bool isDay: true
    property real windSpeed: NaN
    property real windDirection: NaN

    property real high: NaN
    property real low: NaN
    property real precipitationSum: NaN
    property real precipitationProbability: NaN
    property real uvIndex: NaN
    property var sunrise: null
    property var sunset: null

    property date lastUpdated: new Date(0)

    property int retryAttempt: 0
    property bool awaitingResponse: false

    function refresh(): void {
        if (fetcher.running)
            return;

        retryTimer.stop();
        root.awaitingResponse = true;

        const url = "https://api.open-meteo.com/v1/forecast" + "?latitude=" + root.latitude + "&longitude=" + root.longitude + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,dew_point_2m,weather_code,is_day,wind_speed_10m,wind_direction_10m,uv_index" + "&daily=temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max,sunrise,sunset" + "&forecast_days=1" + "&timezone=auto";

        // Without a time limit, one wedged connection would block every later request, because
        // only one may run at a time.
        fetcher.command = ["curl", "-s", "--max-time", "20", url];
        fetcher.running = true;
    }

    function refreshIfStale(): void {
        if (!root.hasData || (Date.now() - root.lastUpdated.getTime()) >= WeatherFormat.REFRESH_IF_OLDER_MS)
            root.refresh();
    }

    function accept(payload: string): void {
        if (!root.awaitingResponse)
            return;
        root.awaitingResponse = false;

        let data;
        try {
            data = JSON.parse(payload);
        } catch (e) {
            root.recordFailure("could not parse the response");
            return;
        }

        if (data.error) {
            root.recordFailure(data.reason);
            return;
        }

        const current = data.current;
        const daily = data.daily;
        if (!current || !daily) {
            root.recordFailure("the response carried no readings");
            return;
        }

        root.temperature = current.temperature_2m;
        root.apparentTemperature = current.apparent_temperature;
        root.humidity = current.relative_humidity_2m;
        root.dewPoint = current.dew_point_2m;
        root.weatherCode = current.weather_code;
        root.isDay = current.is_day === 1;
        root.windSpeed = current.wind_speed_10m;
        root.windDirection = current.wind_direction_10m;
        // Not the daily uv_index_max, which is the solar-noon peak and would still show after dark.
        root.uvIndex = current.uv_index;

        // forecast_days=1, so every daily array holds only today.
        root.high = daily.temperature_2m_max[0];
        root.low = daily.temperature_2m_min[0];
        root.precipitationSum = daily.precipitation_sum[0];
        root.precipitationProbability = daily.precipitation_probability_max[0];
        // Open-Meteo returns these in the location's timezone with no offset, and JavaScript reads
        // them as local time.
        root.sunrise = new Date(daily.sunrise[0]);
        root.sunset = new Date(daily.sunset[0]);

        root.lastUpdated = new Date();
        root.hasData = true;
        root.retryAttempt = 0;
    }

    // After the last retry delay, the service waits for the next background tick.
    function recordFailure(reason: string): void {
        root.awaitingResponse = false;
        console.warn("Weather: fetch failed:", reason);

        if (root.retryAttempt >= WeatherFormat.RETRY_DELAYS_MS.length)
            return;

        retryTimer.interval = WeatherFormat.RETRY_DELAYS_MS[root.retryAttempt];
        root.retryAttempt++;
        retryTimer.restart();
    }

    Process {
        id: fetcher

        stdout: StdioCollector {
            onStreamFinished: root.accept(text)
        }

        // Clearing `awaitingResponse` in recordFailure() makes accept() ignore any output that
        // arrives after this.
        onExited: exitCode => {
            if (exitCode !== 0)
                root.recordFailure("curl exited with " + exitCode);
        }
    }

    Timer {
        id: retryTimer
        repeat: false
        onTriggered: root.refresh()
    }

    Timer {
        interval: WeatherFormat.BACKGROUND_INTERVAL_MS
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
