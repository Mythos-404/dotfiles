import QtQuick
import QtQml
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.ui

Scope {
    id: root

    readonly property var screen: Quickshell.screens.find(s => s.name === Compositor.focusedScreenName) ?? Quickshell.screens[0] ?? null
    readonly property bool fullscreen: Compositor.isFullscreenOn(root.screen)
    readonly property bool hasPopups: Notifs.popups.length > 0

    Binding {
        target: Notifs
        property: "popupInhibited"
        value: root.fullscreen || ShellState.notificationCenterOpen
    }

    PanelWindow {
        screen: root.screen
        visible: root.screen !== null
        anchors {
            top: true
            right: true
            bottom: true
        }
        implicitWidth: 404
        color: "transparent"
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell:notificationPopup"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        mask: Region {
            item: root.hasPopups ? stack : emptyMask
        }

        BackgroundEffect.blurRegion: Region {
            item: root.hasPopups ? stack : emptyMask
            radius: Appearance.popupRadius
        }

        Item {
            id: emptyMask
            width: 0
            height: 0
        }

        Column {
            id: stack

            visible: root.hasPopups
            width: 380
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 8
            anchors.rightMargin: Appearance.barMarginX
            spacing: 8

            Repeater {
                model: Notifs.popups

                NotificationPopup {
                    required property var modelData
                    notification: modelData
                }
            }
        }
    }
}
