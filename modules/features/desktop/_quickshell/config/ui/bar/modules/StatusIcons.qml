import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui
import qs.ui.components

BarGroup {
    id: root

    required property var screen

    readonly property bool isOpen: ShellState.activePopout === "control" && ShellState.activeScreenName === root.screen.name
    readonly property bool hasWifiAdapter: Network.wifiDevices.length > 0
    readonly property bool hasWiredAdapter: Network.wiredDevices.length > 0
    readonly property bool wifiConnected: Network.wifiDevices.some(device => device.connected)
    readonly property bool wiredConnected: Network.wiredDevices.some(device => device.connected)
    readonly property bool btConnected: Bluetooth.available && Bluetooth.connectedDevices.length > 0
    readonly property bool btEnabled: Bluetooth.available && (Bluetooth.adapter?.enabled ?? false)

    readonly property string wifiIcon: {
        if (wifiConnected)
            return "wifi";
        if (!Network.wifiEnabled)
            return "wifi_off";
        return "wifi_find";
    }

    readonly property string bluetoothIcon: {
        if (btConnected)
            return "bluetooth_connected";
        return btEnabled ? "bluetooth" : "bluetooth_disabled";
    }

    readonly property string volumeIcon: {
        if (Audio.muted || Audio.volume <= 0.005)
            return "volume_off";
        return Audio.volume < 0.5 ? "volume_down" : "volume_up";
    }

    readonly property string brightnessIcon: {
        if (Brightness.brightness < 0.35)
            return "brightness_low";
        if (Brightness.brightness < 0.72)
            return "brightness_medium";
        return "brightness_high";
    }

    padding: 9
    spacing: 7
    interactive: true
    active: isOpen

    onClicked: {
        ShellState.controlPowerOpen = false;
        ShellState.togglePopout("control", root.screen.name);
    }

    // GameMode Active Indicator
    MaterialIcon {
        visible: GameMode.available && GameMode.enabled
        Layout.alignment: Qt.AlignVCenter
        text: "sports_esports"
        filled: true
        font.pixelSize: 16
        color: root.isOpen ? Appearance.textOnPrimaryContainer : Appearance.tertiary
    }

    // IdleInhibitor (Caffeine) Active Indicator
    MaterialIcon {
        visible: IdleInhibitor.enabled
        Layout.alignment: Qt.AlignVCenter
        text: "coffee"
        filled: true
        font.pixelSize: 15
        color: root.isOpen ? Appearance.textOnPrimaryContainer : Appearance.primary
    }

    // Muted Microphone Alert
    MaterialIcon {
        visible: Audio.sourceMuted
        Layout.alignment: Qt.AlignVCenter
        text: "mic_off"
        filled: true
        font.pixelSize: 15
        color: Appearance.error
    }

    // Audio Icon + Percentage (supports direct wheel volume & middle-click mute)
    Item {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: volRow.implicitWidth
        implicitHeight: 22

        Row {
            id: volRow
            anchors.centerIn: parent
            spacing: 3

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: root.volumeIcon
                filled: !Audio.muted
                font.pixelSize: 16
                color: Audio.muted ? Appearance.error : (root.isOpen ? Appearance.textOnPrimaryContainer : Appearance.textPrimary)
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: Audio.muted ? "Mute" : Math.round(Audio.volume * 100) + "%"
                font.family: Appearance.numberFontFamily
                font.pixelSize: Appearance.fontSizeTiny
                font.weight: Font.Medium
                color: Audio.muted ? Appearance.error : (root.isOpen ? Appearance.textOnPrimaryContainer : Appearance.textSecondary)
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.MiddleButton
            onClicked: Audio.setMuted(!Audio.muted)
            onWheel: event => {
                if (event.angleDelta.y > 0)
                    Audio.incrementVolume(0.03);
                else if (event.angleDelta.y < 0)
                    Audio.decrementVolume(0.03);
            }
        }
    }

    // DDC / Backlight Brightness Wheel Zone
    Item {
        visible: Brightness.available
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: 18
        implicitHeight: 22

        MaterialIcon {
            anchors.centerIn: parent
            text: root.brightnessIcon
            filled: true
            font.pixelSize: 16
            color: root.isOpen ? Appearance.textOnPrimaryContainer : Appearance.textSecondary
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: event => {
                if (event.angleDelta.y > 0)
                    Brightness.increment(0.05);
                else if (event.angleDelta.y < 0)
                    Brightness.decrement(0.05);
            }
        }
    }

    // Wired Ethernet Status (dedicated icon, independent of Wi-Fi)
    MaterialIcon {
        visible: root.hasWiredAdapter && (root.wiredConnected || !root.hasWifiAdapter)
        Layout.alignment: Qt.AlignVCenter
        text: root.wiredConnected ? "lan" : "cable"
        filled: root.wiredConnected
        font.pixelSize: 16
        color: root.wiredConnected
            ? (root.isOpen ? Appearance.textOnPrimaryContainer : Appearance.textPrimary)
            : Appearance.textMuted
    }

    // Wireless Wi-Fi Status (dedicated icon, independent of Wired Ethernet)
    MaterialIcon {
        visible: root.hasWifiAdapter
        Layout.alignment: Qt.AlignVCenter
        text: root.wifiIcon
        filled: root.wifiConnected
        font.pixelSize: 16
        color: root.wifiConnected
            ? (root.isOpen ? Appearance.textOnPrimaryContainer : Appearance.textPrimary)
            : (Network.wifiEnabled ? (root.isOpen ? Appearance.textOnPrimaryContainer : Appearance.textSecondary) : Appearance.textMuted)
    }

    // Bluetooth Status
    MaterialIcon {
        visible: Bluetooth.available
        Layout.alignment: Qt.AlignVCenter
        text: root.bluetoothIcon
        filled: root.btConnected
        font.pixelSize: 16
        color: root.btConnected
            ? (root.isOpen ? Appearance.textOnPrimaryContainer : Appearance.primary)
            : (root.btEnabled ? (root.isOpen ? Appearance.textOnPrimaryContainer : Appearance.textSecondary) : Appearance.textMuted)
    }
}
