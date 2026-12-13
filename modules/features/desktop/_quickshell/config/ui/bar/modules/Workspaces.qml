import QtQuick
import qs.services
import qs.ui
import qs.ui.components

Row {
    id: root

    required property var screen
    required property var monitor

    readonly property int activeId: monitor?.activeWorkspace?.id ?? Hypr.focusedWorkspace?.id ?? 0
    readonly property var occupied: {
        const map = {};
        for (const workspace of Hypr.workspaces.values) {
            if (workspace.monitor?.name === screen.name)
                map[workspace.id] = true;
        }
        return map;
    }

    spacing: Appearance.tinySpacing

    Repeater {
        model: 10

        Item {
            id: item

            required property int index

            readonly property int workspaceId: index + 1
            readonly property bool active: root.activeId === workspaceId
            readonly property bool occupied: root.occupied[workspaceId] === true

            implicitWidth: 24
            implicitHeight: 24

            Rectangle {
                anchors.fill: parent
                radius: Appearance.fullRadius
                color: item.active ? Appearance.activeWorkspace : item.occupied ? Appearance.occupiedWorkspace : "transparent"
            }

            StateLayer {
                anchors.fill: parent
                radius: Appearance.fullRadius
                hovered: mouse.containsMouse
                pressed: mouse.pressed
            }

            StyledText {
                anchors.centerIn: parent
                text: item.workspaceId
                font.family: Appearance.numberFontFamily
                font.pixelSize: Appearance.fontSizeSmall
                color: item.active ? Appearance.activeWorkspaceText : Appearance.textSecondary
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Hypr.focusWorkspace(String(item.workspaceId))
            }
        }
    }
}
