import QtQuick
import qs.services
import qs.ui
import qs.ui.components

Row {
    id: root

    spacing: 8
    opacity: Resources.ready ? 1.0 : 0.5

    // CPU Ring + Percentage
    Row {
        spacing: 4
        anchors.verticalCenter: parent.verticalCenter

        CircularMeter {
            anchors.verticalCenter: parent.verticalCenter
            size: 20
            strokeWidth: 2.2
            value: Resources.cpuUsage
            icon: "speed"
            iconSize: 10
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(Resources.cpuUsage * 100) + "%"
            font.family: Appearance.numberFontFamily
            font.pixelSize: Appearance.fontSizeTiny
            font.weight: Font.Medium
            color: Resources.cpuUsage > 0.85 ? Appearance.error : Appearance.textPrimary
        }
    }

    // Memory Ring + Percentage
    Row {
        spacing: 4
        anchors.verticalCenter: parent.verticalCenter

        CircularMeter {
            anchors.verticalCenter: parent.verticalCenter
            size: 20
            strokeWidth: 2.2
            value: Resources.memoryUsedRatio
            icon: "memory"
            iconSize: 10
            ringColor: Resources.memoryUsedRatio > 0.88 ? Appearance.error : Appearance.secondary
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(Resources.memoryUsedRatio * 100) + "%"
            font.family: Appearance.numberFontFamily
            font.pixelSize: Appearance.fontSizeTiny
            font.weight: Font.Medium
            color: Resources.memoryUsedRatio > 0.88 ? Appearance.error : Appearance.textPrimary
        }
    }

    // Optional Laptop/UPS Battery Indicator
    Row {
        visible: Resources.hasBattery
        spacing: 3
        anchors.verticalCenter: parent.verticalCenter

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: !Resources.usingBattery ? "battery_charging_full" : (Resources.batteryLevel < 0.2 ? "battery_alert" : "battery_5_bar")
            filled: true
            font.pixelSize: 15
            color: (Resources.usingBattery && Resources.batteryLevel < 0.2) ? Appearance.error : Appearance.primary
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(Resources.batteryLevel * 100) + "%"
            font.family: Appearance.numberFontFamily
            font.pixelSize: Appearance.fontSizeTiny
            font.weight: Font.Medium
            color: Appearance.textPrimary
        }
    }
}
