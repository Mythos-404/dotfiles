import QtQuick
import qs.services
import qs.ui
import qs.ui.components

Row {
    id: root

    readonly property var weekdays: ["日", "一", "二", "三", "四", "五", "六"]
    readonly property string dateText: Qt.formatDateTime(Time.date, "M月d日") + " 周" + weekdays[Time.date.getDay()]

    spacing: Appearance.smallSpacing

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Time.time
        font.family: Appearance.numberFontFamily
        font.pixelSize: Appearance.fontSizeLarge
        color: Appearance.textPrimary
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: "•"
        font.pixelSize: Appearance.fontSizeTiny
        color: Appearance.outline
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: root.dateText
        font.pixelSize: Appearance.fontSizeTiny
        color: Appearance.textSecondary
    }
}
