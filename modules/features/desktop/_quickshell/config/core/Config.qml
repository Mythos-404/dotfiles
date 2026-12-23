pragma Singleton

import Quickshell

Singleton {
    id: root

    function executable(name: string): string {
        return Quickshell.env("QS_" + name.replace(/-/g, "_").toUpperCase()) || name;
    }

    readonly property string stateDirectory: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell"
    readonly property string cacheDirectory: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/quickshell"
    readonly property string wallpaperDirectory: Quickshell.env("QS_WALLPAPER_DIR") || Quickshell.env("HOME") + "/pic/wallpapers"
    readonly property string pinyinDictFile: Quickshell.env("QS_PINYIN_DICT") || ""

    readonly property bool notificationsEnabled: Quickshell.env("QS_NOTIFICATION_HOST") === "1"
    readonly property bool trayEnabled: Quickshell.env("QS_TRAY_HOST") === "1"
    readonly property bool weatherEnabled: Quickshell.env("QS_WEATHER_ENABLED") !== "0"
    readonly property string weatherLocationFile: Quickshell.env("QS_WEATHER_LOCATION_FILE") || "/run/agenix/weather-location"
    readonly property bool updatesEnabled: Quickshell.env("QS_UPDATES_ENABLED") === "1"
    readonly property string updateCommand: Quickshell.env("QS_UPDATE_COMMAND") || ""
}
