pragma Singleton

import Quickshell
import qs.core

Singleton {
    readonly property string state: Config.stateDirectory
    readonly property string cache: Config.cacheDirectory
    readonly property string theme: state + "/theme.json"
    readonly property string notifs: state + "/notifs.json"
    readonly property string wallpapers: Config.wallpaperDirectory
}
