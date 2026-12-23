import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.ui
import qs.ui.components
import qs.ui.notifications

Item {
    id: root

    implicitWidth: 396
    implicitHeight: mainCol.implicitHeight + 28

    readonly property var displayList: Notifs.active.length > 0 ? Notifs.active : Notifs.history.slice(0, 25)
    readonly property bool showingHistory: Notifs.active.length === 0 && Notifs.history.length > 0

    Component.onCompleted: Notifs.markAllRead()

    ColumnLayout {
        id: mainCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 10

        // Header Bar
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            MaterialIcon {
                text: Notifs.dnd ? "notifications_off" : "notifications"
                filled: true
                font.pixelSize: 19
                color: Notifs.dnd ? Appearance.tertiary : Appearance.primary
            }

            StyledText {
                text: root.showingHistory ? "通知历史" : "通知中心"
                font.pixelSize: Appearance.fontSizeMedium
                font.weight: Font.Bold
                color: Appearance.textPrimary
            }

            Rectangle {
                visible: root.displayList.length > 0
                implicitWidth: countTxt.implicitWidth + 10
                implicitHeight: 18
                radius: 9
                color: Appearance.primaryContainer

                StyledText {
                    id: countTxt
                    anchors.centerIn: parent
                    text: String(root.displayList.length)
                    font.family: Appearance.numberFontFamily
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    color: Appearance.textOnPrimaryContainer
                }
            }

            Item {
                Layout.fillWidth: true
            }

            // DND Pill Switch
            Rectangle {
                implicitWidth: dndRow.implicitWidth + 14
                implicitHeight: 26
                radius: 13
                color: Notifs.dnd ? Appearance.tertiaryContainer : (dndMouse.containsMouse ? Appearance.pillHover : Appearance.popupCard)

                Row {
                    id: dndRow
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Notifs.dnd ? "do_not_disturb_on" : "do_not_disturb_off"
                        filled: Notifs.dnd
                        font.pixelSize: 14
                        color: Notifs.dnd ? Appearance.textOnTertiaryContainer : Appearance.textSecondary
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "勿扰"
                        font.pixelSize: Appearance.fontSizeTiny
                        font.weight: Font.Medium
                        color: Notifs.dnd ? Appearance.textOnTertiaryContainer : Appearance.textSecondary
                    }
                }

                MouseArea {
                    id: dndMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Notifs.toggleDnd()
                }
            }

            ActionButton {
                visible: Notifs.list.length > 0
                icon: "clear_all"
                text: "清空"
                onClicked: Notifs.clearAll()
            }
        }

        // Empty State
        Rectangle {
            visible: root.displayList.length === 0
            Layout.fillWidth: true
            implicitHeight: 132
            radius: Appearance.cardRadius
            color: Appearance.popupCard

            Column {
                anchors.centerIn: parent
                spacing: 6

                MaterialIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Notifs.dnd ? "notifications_paused" : "notifications_none"
                    font.pixelSize: 32
                    color: Appearance.textMuted
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Notifs.dnd ? "勿扰模式已开启" : "一切清净，暂无通知"
                    font.pixelSize: Appearance.fontSizeSmall
                    color: Appearance.textSecondary
                }
            }
        }

        // Scrollable Notifications Stream
        ListView {
            id: notifList
            visible: root.displayList.length > 0
            Layout.fillWidth: true
            implicitHeight: Math.min(440, contentHeight)
            spacing: 8
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.displayList

            delegate: NotificationPopup {
                required property var modelData
                width: notifList.width
                notification: modelData
                inCenter: true
            }
        }
    }
}
