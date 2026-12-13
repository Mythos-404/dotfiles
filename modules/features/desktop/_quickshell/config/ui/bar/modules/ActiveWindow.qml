import QtQuick
import qs.services
import qs.ui
import qs.ui.components

Item {
    id: root

    required property var screen
    required property var monitor

    readonly property bool focused: Hypr.focusedMonitorName === screen.name
    readonly property var window: focused ? Hypr.activeToplevel : null
    readonly property string appId: window?.lastIpcObject?.class ?? ""
    readonly property string title: window?.title ?? ""
    readonly property string fallback: monitor?.activeWorkspace?.name ? "Workspace " + monitor.activeWorkspace.name : "Desktop"

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: -2

        StyledText {
            width: parent.width
            visible: text.length > 0
            text: root.appId
            font.pixelSize: Appearance.fontSizeTiny
            color: Appearance.textSecondary
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            text: root.title.length > 0 ? root.title : root.fallback
            font.pixelSize: Appearance.fontSizeNormal
            color: Appearance.textPrimary
            elide: Text.ElideRight
        }
    }
}
