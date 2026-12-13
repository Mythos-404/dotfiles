import QtQuick
import QtQuick.Layouts
import qs.ui

Rectangle {
    id: root

    default property alias content: layout.children
    property real padding: Appearance.groupPadding

    implicitWidth: layout.implicitWidth + padding * 2
    implicitHeight: Appearance.groupHeight
    radius: Appearance.groupRadius
    color: Appearance.groupBackground
    border.width: 1
    border.color: Appearance.groupBorder
    clip: true

    RowLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: root.padding
        spacing: Appearance.smallSpacing
    }
}
