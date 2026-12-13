import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.ui
import qs.ui.bar.modules
import qs.ui.components

Item {
    id: root

    required property var screen

    readonly property var monitor: Hypr.monitorFor(screen)
    readonly property real centerSideWidth: Math.min(420, Math.max(240, screen.width * 0.13))

    Item {
        id: leftSection

        anchors.left: parent.left
        anchors.leftMargin: Appearance.pagePadding
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(520, screen.width * 0.22)
        height: parent.height

        ActiveWindow {
            anchors.fill: parent
            screen: root.screen
            monitor: root.monitor
        }
    }

    RowLayout {
        id: centerSection

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: Appearance.spacing

        BarGroup {
            Layout.preferredWidth: root.centerSideWidth
            Layout.alignment: Qt.AlignVCenter

            ResourceStats {}

            Media {
                Layout.fillWidth: true
            }
        }

        BarGroup {
            Layout.alignment: Qt.AlignVCenter

            Workspaces {
                screen: root.screen
                monitor: root.monitor
            }
        }

        BarGroup {
            Layout.alignment: Qt.AlignVCenter

            Clock {}
        }
    }

    RowLayout {
        id: rightSection

        anchors.right: parent.right
        anchors.rightMargin: Appearance.pagePadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Appearance.spacing

        BarGroup {
            visible: Tray.allItems.length > 0
            Layout.alignment: Qt.AlignVCenter

            TrayItems {}
        }

        BarGroup {
            Layout.alignment: Qt.AlignVCenter

            StatusIcons {}
        }
    }
}
