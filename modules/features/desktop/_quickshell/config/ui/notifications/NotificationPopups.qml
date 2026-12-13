import QtQuick
import QtQml
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.ui

Scope {
    id: root

    readonly property var screen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitorName) ?? Quickshell.screens[0] ?? null
    readonly property var monitor: Hypr.monitorFor(root.screen)
    readonly property bool fullscreen: monitor?.activeWorkspace?.toplevels.values.some(toplevel => (toplevel.lastIpcObject?.fullscreen ?? 0) > 1) ?? false

    Binding {
        target: Notifs
        property: "popupInhibited"
        value: root.fullscreen || ShellState.notificationCenterOpen
    }

    PanelWindow {
        screen: root.screen
        visible: Notifs.popups.length > 0 && root.screen !== null
        anchors {
            top: true
            right: true
            bottom: true
        }
        implicitWidth: 404
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:notificationPopup"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {
            item: stack
        }

        Column {
            id: stack

            width: 380
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: Appearance.barHeight + 8
            anchors.rightMargin: 12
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
