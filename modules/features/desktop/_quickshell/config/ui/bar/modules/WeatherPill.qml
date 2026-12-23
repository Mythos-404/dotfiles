import QtQuick
import qs.services
import qs.ui
import qs.ui.components

Row {
    id: root

    // Only shown when encrypted secret file is configured & weather data is loaded (never shows location name)
    readonly property bool shown: Weather.available && Weather.configured && Weather.hasData

    visible: shown
    spacing: 4

    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        text: Weather.icon
        filled: true
        font.pixelSize: 16
        color: Appearance.tertiary
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(Weather.temperature) + "°"
        font.family: Appearance.numberFontFamily
        font.pixelSize: Appearance.fontSizeSmall
        font.weight: Font.DemiBold
        color: Appearance.textPrimary
    }
}
