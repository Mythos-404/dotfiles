import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.ui
import qs.ui.components

Scope {
    id: root

    readonly property var screen: Quickshell.screens.find(s => s.name === Compositor.focusedScreenName) ?? Quickshell.screens[0] ?? null
    readonly property real screenWidth: screen ? screen.width : (window.width > 0 ? window.width : 1920)
    readonly property bool surfaceActive: Osd.visible || fadeOutTimer.running

    readonly property string icon: {
        if (Osd.kind === "brightness")
            return Osd.value < 0.35 ? "brightness_low" : (Osd.value < 0.72 ? "brightness_medium" : "brightness_high");
        if (Osd.kind === "microphone")
            return Osd.muted ? "mic_off" : "mic";
        return Osd.muted ? "volume_off" : (Osd.value < 0.5 ? "volume_down" : "volume_up");
    }
    readonly property string label: {
        if (Osd.kind === "brightness")
            return "亮度";
        if (Osd.kind === "microphone")
            return "麦克风";
        return "音量";
    }

    Connections {
        target: Osd
        function onVisibleChanged() {
            if (Osd.visible)
                fadeOutTimer.stop();
            else
                fadeOutTimer.restart();
        }
    }

    Timer {
        id: fadeOutTimer
        interval: Appearance.animFast + 20
    }

    PanelWindow {
        id: window

        screen: root.screen
        visible: root.screen !== null
        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }
        color: "transparent"
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell:osd"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        mask: Region {
            item: emptyMask
        }

        BackgroundEffect.blurRegion: Region {
            item: root.surfaceActive ? osdBox : emptyMask
            radius: 28
        }

        Item {
            id: emptyMask
            width: 0
            height: 0
        }

        Rectangle {
            id: osdBox

            visible: root.surfaceActive
            x: Math.round((root.screenWidth - width) / 2)
            y: Osd.visible ? 10 : 2
            width: 288
            height: 54
            radius: 27
            color: Appearance.popupBackground
            border.width: 1
            border.color: Appearance.popupBorder
            opacity: Osd.visible ? 1.0 : 0.0
            scale: Osd.visible ? 1.0 : 0.96
            transformOrigin: Item.Top

            Behavior on y {
                NumberAnimation {
                    duration: Appearance.animNormal
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.expressiveCurve
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.animFast
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: Appearance.animNormal
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.expressiveCurve
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 12

                MaterialIcon {
                    Layout.alignment: Qt.AlignVCenter
                    text: root.icon
                    filled: true
                    font.pixelSize: 22
                    color: Osd.muted ? Appearance.error : Appearance.primary
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        StyledText {
                            Layout.fillWidth: true
                            text: root.label
                            font.pixelSize: Appearance.fontSizeTiny
                            font.weight: Font.Medium
                            color: Appearance.textSecondary
                        }

                        StyledText {
                            text: Osd.muted ? "Muted" : Math.round(Osd.value * 100) + "%"
                            font.family: Appearance.numberFontFamily
                            font.pixelSize: Appearance.fontSizeSmall
                            font.weight: Font.Bold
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
