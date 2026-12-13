import QtQuick
import qs.ui

Item {
    id: root

    property real value: 0
    property color fillColor: Appearance.primary

    implicitHeight: 6

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Qt.alpha(Appearance.textSecondary, 0.25)
    }

    Rectangle {
        width: Math.max(0, Math.min(1, root.value)) * parent.width
        height: parent.height
        radius: height / 2
        color: root.fillColor

        Behavior on width {
            NumberAnimation {
                duration: Appearance.animationDuration
                easing.type: Easing.OutCubic
            }
        }
    }
}
