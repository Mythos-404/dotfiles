pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property bool available: Config.weatherEnabled
    readonly property bool loading: fetchProc.running
    property bool configured: false
    property bool hasData: false
    property string lastError: ""
    property string description: ""
    property string weatherCode: ""
    property real temperature: 0
    property real feelsLike: 0
    property real humidity: 0
    property real windSpeed: 0
    property date updated: new Date(0)

    readonly property string fetchScript: [
        "set -euo pipefail",
        "file=\"$1\"",
        "curl_bin=\"$2\"",
        "[[ -r \"$file\" ]] || exit 20",
        "raw=\"\"",
        "while IFS= read -r line || [[ -n \"$line\" ]]; do",
        "  line=\"${line%%#*}\"",
        "  line=\"${line#\"${line%%[![:space:]]*}\"}\"",
        "  line=\"${line%\"${line##*[![:space:]]}\"}\"",
        "  [[ -z \"$line\" ]] && continue",
        "  if [[ \"$line\" == WEATHER_LOCATION=* ]]; then",
        "    line=\"${line#WEATHER_LOCATION=}\"",
        "  fi",
        "  line=\"${line#\\\"}\"; line=\"${line%\\\"}\"",
        "  line=\"${line#\\'}\"; line=\"${line%\\'}\"",
        "  if [[ -n \"$line\" ]]; then raw=\"$line\"; break; fi",
        "done < \"$file\"",
        "[[ -n \"$raw\" ]] || exit 20",
        "LC_ALL=C",
        "encoded=\"\"",
        "for (( i=0; i<${#raw}; i++ )); do",
        "  c=\"${raw:i:1}\"",
        "  case \"$c\" in",
        "    [a-zA-Z0-9.~_,-]) encoded+=\"$c\" ;;",
        "    *) ord=$(( $(printf '%d' \"'$c\") & 0xFF )); printf -v hex '%%%02X' \"$ord\"; encoded+=\"$hex\" ;;",
        "  esac",
        "done",
        "printf 'url = \"https://wttr.in/%s?format=j1\"\\n' \"$encoded\" | \"$curl_bin\" -fsSL --max-time 15 -H 'Accept-Language: zh-CN' --config -"
    ].join("\n")

    function iconForCode(code: string): string {
        const num = Number(code);
        if (num === 113)
            return "clear_day";
        if ([116].includes(num))
            return "partly_cloudy_day";
        if ([119, 122].includes(num))
            return "cloud";
        if ([143, 248, 260].includes(num))
            return "foggy";
        if ([176, 263, 266, 293, 296, 299, 302, 305, 308, 353, 356, 359].includes(num))
            return "rainy";
        if ([179, 182, 185, 281, 284, 311, 314, 317, 350, 362, 365, 374, 377].includes(num))
            return "weather_mix";
        if ([200, 386, 389, 392, 395].includes(num))
            return "thunderstorm";
        if ([227, 230, 320, 323, 326, 329, 332, 335, 338, 368, 371].includes(num))
            return "weather_snowy";
        return "partly_cloudy_day";
    }

    readonly property string icon: iconForCode(weatherCode)

    function reload(): void {
        if (!available || fetchProc.running)
            return;
        fetchProc.command = [
            Config.executable("bash"),
            "-c",
            fetchScript,
            "weather-fetch",
            Config.weatherLocationFile,
            Config.executable("curl")
        ];
        fetchProc.running = true;
    }

    function parse(text: string): void {
        try {
            const json = JSON.parse(text);
            const current = json.current_condition?.[0];
            if (!current)
                throw new Error("Missing current weather");

            // Never parse or store nearest_area / city to prevent any location exposure
            description = current.lang_zh?.[0]?.value ?? current.weatherDesc?.[0]?.value ?? "";
            weatherCode = current.weatherCode ?? "";
            temperature = Number(current.temp_C ?? 0);
            feelsLike = Number(current.FeelsLikeC ?? current.temp_C ?? 0);
            humidity = Number(current.humidity ?? 0);
            windSpeed = Number(current.windspeedKmph ?? 0);
            updated = new Date();
            configured = true;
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
            if (code === 20) {
                root.configured = false;
                root.hasData = false;
                root.lastError = "";
                return;
            }
            root.configured = true;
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
                configured: root.configured,
                loading: root.loading,
                hasData: root.hasData,
                description: root.description,
                weatherCode: root.weatherCode,
                temperature: root.temperature,
                feelsLike: root.feelsLike,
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
