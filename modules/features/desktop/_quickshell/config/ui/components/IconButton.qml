import QtQuick
import qs.ui

Item {
    id: root

    property string icon: ""
    property color color: Appearance.textPrimary
    property int iconSize: Appearance.iconSize
    property bool active: false

    signal clicked()

    implicitWidth: Appearance.groupHeight - 4
    implicitHeight: Appearance.groupHeight - 4
    opacity: enabled ? 1 : 0.45

    Rectangle {
        anchors.fill: parent
        radius: Appearance.fullRadius
        color: root.active ? Appearance.primaryContainer : "transparent"
    }

    StateLayer {
        anchors.fill: parent
        radius: Appearance.fullRadius
        hovered: mouse.containsMouse
        pressed: mouse.pressed
    }

    MaterialIcon {
        anchors.centerIn: parent
        text: root.icon
        font.pixelSize: root.iconSize
        color: root.active ? Appearance.textOnPrimaryContainer : root.color
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.enabled)
                root.clicked();
        }
    }
}
