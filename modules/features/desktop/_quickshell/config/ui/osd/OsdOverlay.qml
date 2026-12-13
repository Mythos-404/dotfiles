import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.ui
import qs.ui.components

Scope {
    id: root

    readonly property var screen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitorName) ?? Quickshell.screens[0] ?? null
    readonly property string icon: {
        if (Osd.kind === "brightness")
            return "brightness_6";
        if (Osd.kind === "microphone")
            return Osd.muted ? "mic_off" : "mic";
        return Osd.muted ? "volume_off" : "volume_up";
    }
    readonly property string label: {
        if (Osd.kind === "brightness")
            return "亮度";
        if (Osd.kind === "microphone")
            return "麦克风";
        return "音量";
    }

    PanelWindow {
        id: window

        screen: root.screen
        visible: Osd.visible && root.screen !== null
        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:osd"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {
            item: osdBox
        }

        Rectangle {
            id: osdBox

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Appearance.barHeight + 10
            width: 320
            height: 68
            radius: Appearance.popupRadius
            color: Appearance.popupBackground
            border.width: 1
            border.color: Appearance.popupBorder

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 12

                MaterialIcon {
                    Layout.alignment: Qt.AlignVCenter
                    text: root.icon
                    font.pixelSize: 26
                    color: Osd.muted ? Appearance.error : Appearance.textPrimary
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        StyledText {
                            Layout.fillWidth: true
                            text: root.label
                            font.pixelSize: Appearance.fontSizeSmall
                            color: Appearance.textSecondary
                        }

                        StyledText {
                            text: Osd.muted ? "Muted" : Math.round(Osd.value * 100) + "%"
                            font.family: Appearance.numberFontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                            color: Osd.muted ? Appearance.error : Appearance.textPrimary
                        }
                    }

                    ProgressBar {
                        Layout.fillWidth: true
                        value: Osd.value
                        fillColor: Osd.muted ? Appearance.error : Appearance.primary
                    }
                }
            }
        }
    }
}
