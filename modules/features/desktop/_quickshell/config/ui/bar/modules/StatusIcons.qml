import QtQuick
import qs.services
import qs.ui
import qs.ui.components

Row {
    id: root

    readonly property bool wifiConnected: Network.wifiDevices.some(device => device.connected)
    readonly property bool wiredConnected: Network.wiredDevices.some(device => device.connected)
    readonly property string networkIcon: {
        if (wifiConnected)
            return "wifi";
        if (wiredConnected)
            return "settings_ethernet";
        if (!Network.wifiEnabled)
            return "wifi_off";
        return "wifi_find";
    }
    readonly property string bluetoothIcon: {
        if (!Bluetooth.available)
            return "bluetooth_disabled";
        if (Bluetooth.connectedDevices.length > 0)
            return "bluetooth_connected";
        return Bluetooth.adapter?.enabled ? "bluetooth" : "bluetooth_disabled";
    }
    readonly property string volumeIcon: {
        if (Audio.muted || Audio.volume === 0)
            return "volume_off";
        return Audio.volume < 0.5 ? "volume_down" : "volume_up";
    }

    spacing: 0

    IconButton {
        icon: root.volumeIcon
        iconSize: Appearance.smallIconSize + 1
        color: Audio.muted ? Appearance.error : Appearance.textSecondary
        onClicked: Audio.setMuted(!Audio.muted)
    }

    IconButton {
        visible: Audio.sourceMuted
        icon: "mic_off"
        iconSize: Appearance.smallIconSize + 1
        color: Appearance.error
        onClicked: Audio.setSourceMuted(false)
    }

    Item {
        implicitWidth: 26
        implicitHeight: 26

        MaterialIcon {
            anchors.centerIn: parent
            text: root.networkIcon
            font.pixelSize: Appearance.smallIconSize + 1
            color: Appearance.textSecondary
        }
    }

    Item {
        visible: Bluetooth.available
        implicitWidth: 26
        implicitHeight: 26

        MaterialIcon {
            anchors.centerIn: parent
            text: root.bluetoothIcon
            font.pixelSize: Appearance.smallIconSize + 1
            color: Appearance.textSecondary
        }
    }

    Item {
        implicitWidth: 26
        implicitHeight: 26

        MaterialIcon {
            anchors.centerIn: parent
            text: Notifs.dnd ? "notifications_off" : "notifications"
            font.pixelSize: Appearance.smallIconSize + 1
            color: Notifs.unreadCount > 0 ? Appearance.textPrimary : Appearance.textSecondary
        }

        Rectangle {
            visible: !Notifs.dnd && Notifs.unreadCount > 0
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: 1
            anchors.topMargin: 1
            width: Math.max(14, badgeText.implicitWidth + 5)
            height: 14
            radius: Appearance.fullRadius
            color: Appearance.error

            StyledText {
                id: badgeText
                anchors.centerIn: parent
                text: Notifs.unreadCount > 9 ? "9+" : Notifs.unreadCount
                font.family: Appearance.numberFontFamily
                font.pixelSize: 8
                color: Appearance.textOnError
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            hoverEnabled: true
        }
    }
}
