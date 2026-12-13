import QtQuick
import Quickshell
import qs.services
import qs.ui
import qs.ui.components

Row {
    id: root

    visible: Tray.allItems.length > 0
    spacing: Appearance.tinySpacing

    Repeater {
        model: Tray.allItems

        Item {
            id: item

            required property var modelData

            implicitWidth: 24
            implicitHeight: 24

            Image {
                id: iconImage

                anchors.centerIn: parent
                width: 16
                height: 16
                sourceSize.width: 16
                sourceSize.height: 16
                source: item.modelData.icon ? Quickshell.iconPath(item.modelData.icon) : ""
                asynchronous: true
                visible: status === Image.Ready
            }

            MaterialIcon {
                anchors.centerIn: parent
                text: "apps"
                font.pixelSize: Appearance.smallIconSize
                color: Appearance.textSecondary
                visible: iconImage.status !== Image.Ready
            }

            StateLayer {
                anchors.fill: parent
                radius: Appearance.fullRadius
                hovered: mouse.containsMouse
                pressed: mouse.pressed
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Tray.activate(item.modelData.id)
            }
        }
    }
}
