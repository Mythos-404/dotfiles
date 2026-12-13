pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property bool available: Config.weatherEnabled
    readonly property bool loading: fetchProc.running
    property bool hasData: false
    property string lastError: ""
    property string city: ""
    property string description: ""
    property string weatherCode: ""
    property real temperature: 0
    property real humidity: 0
    property real windSpeed: 0
    property date updated: new Date(0)

    function reload(): void {
        if (!available)
            return;
        const location = Config.weatherLocation.trim();
        const url = location.length > 0 ? "https://wttr.in/" + encodeURIComponent(location) + "?format=j1" : "https://wttr.in/?format=j1";
        fetchProc.command = [Config.executable("curl"), "-fsSL", "--max-time", "15", url];
        fetchProc.running = true;
    }

    function parse(text: string): void {
        try {
            const json = JSON.parse(text);
            const current = json.current_condition?.[0];
            const area = json.nearest_area?.[0];
            if (!current)
                throw new Error("Missing current weather");

            city = area?.areaName?.[0]?.value ?? Config.weatherLocation;
            description = current.weatherDesc?.[0]?.value ?? "";
            weatherCode = current.weatherCode ?? "";
            temperature = Number(current.temp_C ?? 0);
            humidity = Number(current.humidity ?? 0);
            windSpeed = Number(current.windspeedKmph ?? 0);
            updated = new Date();
            hasData = true;
            lastError = "";
        } catch (exception) {
            lastError = "Unable to parse weather data";
        }
    }

    Component.onCompleted: {
        if (available)
            reload();
    }

    Timer {
        interval: 1800000
        repeat: true
        running: root.available
        onTriggered: root.reload()
    }

    Process {
        id: fetchProc

        stdout: StdioCollector {
            id: output
        }

        onExited: (code, status) => {
            if (code !== 0) {
                root.lastError = "Weather request failed";
                return;
            }
            root.parse(output.text);
        }
    }

    IpcHandler {
        target: "weather"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                loading: root.loading,
                hasData: root.hasData,
                city: root.city,
                description: root.description,
                weatherCode: root.weatherCode,
                temperature: root.temperature,
                humidity: root.humidity,
                windSpeed: root.windSpeed,
                updated: root.updated.getTime(),
                error: root.lastError
            });
        }

        function reload(): void {
            root.reload();
        }
    }
}
