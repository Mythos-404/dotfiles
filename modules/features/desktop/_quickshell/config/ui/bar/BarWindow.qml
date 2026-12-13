import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.ui
import qs.ui.bar

PanelWindow {
    id: root

    required property var screen

    readonly property var monitor: Hypr.monitorFor(screen)
    readonly property var activeWorkspace: monitor?.activeWorkspace ?? null
    readonly property bool fullscreen: activeWorkspace ? activeWorkspace.toplevels.values.some(toplevel => (toplevel.lastIpcObject?.fullscreen ?? 0) > 1) : false

    screen: root.screen
    visible: !fullscreen
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Appearance.barHeight
    exclusiveZone: visible ? Appearance.barHeight : 0
    color: Appearance.barBackground
    WlrLayershell.namespace: "quickshell:bar"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {
        item: background
    }

    Rectangle {
        id: background

        anchors.fill: parent
        color: Appearance.barBackground
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Appearance.barBorder
    }

    BarContent {
        anchors.fill: parent
        screen: root.screen
    }
}
