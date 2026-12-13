pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property date date: clock.date
    readonly property int hours: clock.hours
    readonly property int minutes: clock.minutes
    readonly property int seconds: clock.seconds
    readonly property string time: Qt.formatDateTime(date, "HH:mm")
    readonly property string timeWithSeconds: Qt.formatDateTime(date, "HH:mm:ss")
    readonly property string dateString: Qt.formatDateTime(date, "yyyy-MM-dd")

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }
}
