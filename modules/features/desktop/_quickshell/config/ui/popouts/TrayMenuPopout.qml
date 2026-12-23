import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.ui
import qs.ui.components

Item {
    id: root

    implicitWidth: 236
    implicitHeight: mainCol.implicitHeight + 16

    property var submenuStack: []
    readonly property var currentMenu: submenuStack.length > 0 ? submenuStack[submenuStack.length - 1] : ShellState.trayMenuHandle
    readonly property bool isPinned: ShellState.trayMenuItemId.length > 0 && Tray.pinnedItems.some(i => i.id === ShellState.trayMenuItemId)

    QsMenuOpener {
        id: opener
        menu: root.currentMenu
    }

    ColumnLayout {
        id: mainCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 8
        spacing: 3

        // Tray App Title or Submenu Back Header
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 28
            radius: 10
            color: root.submenuStack.length > 0 && backMouse.containsMouse ? Appearance.pillHover : "transparent"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 6

                MaterialIcon {
                    visible: root.submenuStack.length > 0
                    text: "arrow_back"
                    font.pixelSize: 15
                    color: Appearance.primary
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.submenuStack.length > 0 ? "返回上级菜单" : ShellState.trayMenuTitle
                    font.pixelSize: Appearance.fontSizeTiny
                    font.weight: Font.DemiBold
                    color: root.submenuStack.length > 0 ? Appearance.primary : Appearance.textMuted
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                id: backMouse
                enabled: root.submenuStack.length > 0
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.submenuStack = root.submenuStack.slice(0, root.submenuStack.length - 1)
            }
        }

        // Menu Entries
        Repeater {
            model: opener.children

            Item {
                id: entryItem
                required property var modelData
                required property int index

                Layout.fillWidth: true
                implicitHeight: modelData.isSeparator ? 9 : 30
                visible: !modelData.isSeparator || index > 0

                // Separator line
                Rectangle {
                    visible: entryItem.modelData.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    height: 1
                    color: Qt.alpha(Appearance.outlineVariant, 0.45)
                }

                // Interactive Menu Row
                Rectangle {
                    visible: !entryItem.modelData.isSeparator
                    anchors.fill: parent
                    radius: 10
                    color: entryMouse.containsMouse && entryItem.modelData.enabled ? Appearance.pillHover : "transparent"
                    opacity: entryItem.modelData.enabled ? 1.0 : 0.42

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        // Checkbox / Radio state indicator
                        MaterialIcon {
                            visible: entryItem.modelData.buttonType !== QsMenuButtonType.None
                            text: {
                                if (entryItem.modelData.buttonType === QsMenuButtonType.RadioButton)
                                    return entryItem.modelData.checkState === Qt.Checked ? "radio_button_checked" : "radio_button_unchecked";
                                return entryItem.modelData.checkState === Qt.Checked ? "check_box" : "check_box_outline_blank";
                            }
                            filled: entryItem.modelData.checkState === Qt.Checked
                            font.pixelSize: 15
                            color: entryItem.modelData.checkState === Qt.Checked ? Appearance.primary : Appearance.textSecondary
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: (entryItem.modelData.text || "").replace(/_/g, "")
                            font.pixelSize: Appearance.fontSizeSmall
                            color: Appearance.textPrimary
                            elide: Text.ElideRight
                        }

                        MaterialIcon {
                            visible: entryItem.modelData.hasChildren
                            text: "chevron_right"
                            font.pixelSize: 16
                            color: Appearance.textSecondary
                        }
                    }

                    MouseArea {
                        id: entryMouse
                        anchors.fill: parent
                        enabled: entryItem.modelData.enabled
                        hoverEnabled: true
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (entryItem.modelData.hasChildren) {
                                root.submenuStack = root.submenuStack.concat([entryItem.modelData]);
                            } else {
                                entryItem.modelData.triggered();
                                ShellState.closePopout();
                            }
                        }
                    }
                }
            }
        }

        // Bottom Divider + Pin to Bar Toggle
        Rectangle {
            visible: ShellState.trayMenuItemId.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            height: 1
            color: Qt.alpha(Appearance.outlineVariant, 0.45)
        }

        Rectangle {
            visible: ShellState.trayMenuItemId.length > 0
            Layout.fillWidth: true
            implicitHeight: 30
            radius: 10
            color: pinMouse.containsMouse ? Appearance.pillHover : "transparent"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 8

                MaterialIcon {
                    text: "keep"
                    filled: root.isPinned
                    font.pixelSize: 15
                    color: root.isPinned ? Appearance.primary : Appearance.textSecondary
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.isPinned ? "从顶栏收起至抽屉" : "固定到顶栏常驻"
                    font.pixelSize: Appearance.fontSizeSmall
                    color: root.isPinned ? Appearance.primary : Appearance.textPrimary
                }
            }

            MouseArea {
                id: pinMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Tray.togglePin(ShellState.trayMenuItemId)
            }
        }
    }
}
