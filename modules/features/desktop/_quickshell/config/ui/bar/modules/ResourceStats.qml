import QtQuick
import qs.services
import qs.ui
import qs.ui.components

Row {
    id: root

    spacing: Appearance.smallSpacing
    opacity: Resources.ready ? 1 : 0.45

    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        text: "memory"
        font.pixelSize: Appearance.smallIconSize
        color: Resources.memoryUsedRatio > 0.85 ? Appearance.error : Appearance.textSecondary
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(Resources.memoryUsedRatio * 100) + "%"
        font.family: Appearance.numberFontFamily
        font.pixelSize: Appearance.fontSizeTiny
        color: Resources.memoryUsedRatio > 0.85 ? Appearance.error : Appearance.textSecondary
    }

    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        text: "speed"
        font.pixelSize: Appearance.smallIconSize
        color: Resources.cpuUsage > 0.85 ? Appearance.error : Appearance.textSecondary
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(Resources.cpuUsage * 100) + "%"
        font.family: Appearance.numberFontFamily
        font.pixelSize: Appearance.fontSizeTiny
        color: Resources.cpuUsage > 0.85 ? Appearance.error : Appearance.textSecondary
    }
}
