import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui
import qs.ui.components

BarGroup {
    id: root

    required property var screen

    readonly property var weekdays: ["日", "一", "二", "三", "四", "五", "六"]
    readonly property string dateText: Qt.formatDateTime(Time.date, "M月d日") + " 周" + weekdays[Time.date.getDay()]
    readonly property bool isOpen: ShellState.activePopout === "notifications" && ShellState.activeScreenName === root.screen.name
    readonly property bool hasUnread: !Notifs.dnd && Notifs.unreadCount > 0

    padding: 10
    spacing: 6
    interactive: true
    active: isOpen

    onClicked: ShellState.togglePopout("notifications", root.screen.name)
    onRightClicked: Notifs.toggleDnd()

    StyledText {
        Layout.alignment: Qt.AlignVCenter
        text: Time.time
        font.family: Appearance.numberFontFamily
        font.pixelSize: Appearance.fontSizeNormal + 1
        font.weight: Font.Bold
        color: root.isOpen ? Appearance.textOnPrimaryContainer : Appearance.textPrimary
    }

    Rectangle {
        Layout.alignment: Qt.AlignVCenter
        width: 3
        height: 3
        radius: 1.5
        color: root.isOpen ? Qt.alpha(Appearance.textOnPrimaryContainer, 0.5) : Appearance.outlineVariant
    }

    StyledText {
        Layout.alignment: Qt.AlignVCenter
        text: root.dateText
        font.pixelSize: Appearance.fontSizeTiny
        font.weight: Font.Medium
        color: root.isOpen ? Appearance.textOnPrimaryContainer : Appearance.textSecondary
    }

    // Notification Bell + Badge
    Row {
        Layout.alignment: Qt.AlignVCenter
        spacing: 3

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: Notifs.dnd ? "notifications_off" : (root.hasUnread ? "notifications_active" : "notifications")
            filled: Notifs.dnd || root.hasUnread || root.isOpen
            font.pixelSize: 16
            color: {
                if (root.isOpen)
                    return Appearance.textOnPrimaryContainer;
                if (Notifs.dnd)
                    return Appearance.tertiary;
                if (root.hasUnread)
                    return Appearance.primary;
                return Appearance.textSecondary;
            }
        }

        Rectangle {
            visible: root.hasUnread
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(15, badgeText.implicitWidth + 7)
            height: 15
            radius: Appearance.fullRadius
            color: root.isOpen ? Appearance.primary : Appearance.primaryContainer

            StyledText {
                id: badgeText
                anchors.centerIn: parent
                text: Notifs.unreadCount > 99 ? "99+" : String(Notifs.unreadCount)
                font.family: Appearance.numberFontFamily
                font.pixelSize: 9
                font.weight: Font.Bold
                color: root.isOpen ? Appearance.textOnPrimary : Appearance.textOnPrimaryContainer
            }
        }
    }
}
