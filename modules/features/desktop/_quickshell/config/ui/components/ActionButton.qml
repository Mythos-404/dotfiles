import QtQuick
import qs.ui

Rectangle {
    id: root

    property string text: ""

    signal clicked()

    implicitWidth: label.implicitWidth + 18
    implicitHeight: 26
    radius: Appearance.fullRadius
    color: mouse.containsMouse ? Appearance.hoverOverlay : Appearance.groupBackground
    border.width: 1
    border.color: Appearance.groupBorder

    StyledText {
        id: label

        anchors.centerIn: parent
        text: root.text
        font.pixelSize: Appearance.fontSizeSmall
        color: Appearance.textPrimary
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
