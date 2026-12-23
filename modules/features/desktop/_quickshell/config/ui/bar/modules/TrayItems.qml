import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.ui
import qs.ui.components

BarGroup {
    id: root

    required property var screen

    readonly property var pinned: Tray.pinnedItems
    readonly property var unpinned: Tray.unpinnedItems
    readonly property bool hasUnpinned: unpinned.length > 0
    readonly property bool hasAny: Tray.allItems.length > 0

    visible: hasAny
    padding: 5
    spacing: 3

    function resolveTrayIcon(rawIcon: string): string {
        if (!rawIcon)
            return "";
        if (rawIcon.startsWith("image://qsimage/") || rawIcon.startsWith("/") || rawIcon.startsWith("file://"))
            return rawIcon;
        if (rawIcon.startsWith("image://icon/")) {
            const name = decodeURIComponent(rawIcon.slice("image://icon/".length).split("?")[0]);
            return Quickshell.iconPath(name, true) || "";
        }
        if (rawIcon.startsWith("image://"))
            return rawIcon;
        return Quickshell.iconPath(rawIcon, true) || "";
    }

    function fallbackTraySymbol(itemObj): string {
        const key = ((itemObj?.id ?? "") + " " + (itemObj?.title ?? "") + " " + (itemObj?.icon ?? "")).toLowerCase();
        if (key.includes("udisk") || key.includes("media") || key.includes("optical") || key.includes("drive"))
            return "hard_drive";
        if (key.includes("fcitx") || key.includes("rime") || key.includes("input") || key.includes("keyboard"))
            return "translate";
        if (key.includes("obs"))
            return "videocam";
        if (key.includes("bluetooth") || key.includes("blueman"))
            return "bluetooth";
        if (key.includes("nm") || key.includes("network"))
            return "lan";
        return "deployed_code";
    }

    function handleTrayClick(itemObj, visualItem, button): void {
        const mapped = visualItem.mapToItem(null, visualItem.width / 2, visualItem.height);
        if (button === Qt.LeftButton) {
            if (itemObj.onlyMenu && itemObj.hasMenu)
                ShellState.openTrayMenu(itemObj, mapped.x, root.screen.name);
            else
                Tray.activate(itemObj.id);
        } else if (button === Qt.RightButton) {
            if (itemObj.hasMenu)
                ShellState.openTrayMenu(itemObj, mapped.x, root.screen.name);
            else
                Tray.secondaryActivate(itemObj.id);
        } else if (button === Qt.MiddleButton) {
            Tray.togglePin(itemObj.id);
        }
    }

    // Drawer Toggle Button for Unpinned Items
    Item {
        visible: root.hasUnpinned
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: !ShellState.trayDrawerOpen && root.pinned.length === 0 ? toggleRow.implicitWidth + 8 : 20
        implicitHeight: 22

        StateLayer {
            anchors.fill: parent
            radius: Appearance.fullRadius
            hovered: toggleMouse.containsMouse
            pressed: toggleMouse.pressed
        }

        Row {
            id: toggleRow
            anchors.centerIn: parent
            spacing: 2

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: ShellState.trayDrawerOpen ? "chevron_right" : "chevron_left"
                font.pixelSize: 16
                color: Appearance.textSecondary
            }

            StyledText {
                visible: !ShellState.trayDrawerOpen && root.pinned.length === 0
                anchors.verticalCenter: parent.verticalCenter
                text: String(root.unpinned.length)
                font.family: Appearance.numberFontFamily
                font.pixelSize: 10
                font.weight: Font.DemiBold
                color: Appearance.textSecondary
            }
        }

        MouseArea {
            id: toggleMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ShellState.trayDrawerOpen = !ShellState.trayDrawerOpen
        }
    }

    // Collapsible Unpinned Items Strip
    Item {
        id: drawerBox
        visible: root.hasUnpinned && (ShellState.trayDrawerOpen || implicitWidth > 1)
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: (root.hasUnpinned && ShellState.trayDrawerOpen) ? unpinnedRow.implicitWidth : 0
        implicitHeight: 22
        clip: true

        Behavior on implicitWidth {
            NumberAnimation {
                duration: Appearance.animNormal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.standardCurve
            }
        }

        Row {
            id: unpinnedRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            opacity: ShellState.trayDrawerOpen ? 1.0 : 0.0

            Behavior on opacity {
                NumberAnimation {
                    duration: Appearance.animFast
                }
            }

            Repeater {
                model: root.unpinned

                Item {
                    id: unpinnedDelegate
                    required property var modelData
                    readonly property bool isMenuTarget: ShellState.activePopout === "trayMenu" && ShellState.trayMenuItemId === modelData.id

                    implicitWidth: 22
                    implicitHeight: 22
                    width: 22
                    height: 22

                    Rectangle {
                        anchors.fill: parent
                        radius: Appearance.fullRadius
                        color: unpinnedDelegate.isMenuTarget ? Appearance.primaryContainer : "transparent"
                    }

                    StateLayer {
                        anchors.fill: parent
                        radius: Appearance.fullRadius
                        hovered: uMouse.containsMouse
                        pressed: uMouse.pressed
                    }

                    Image {
                        id: uIcon
                        anchors.centerIn: parent
                        width: 15
                        height: 15
                        sourceSize.width: 32
                        sourceSize.height: 32
                        smooth: true
                        mipmap: true
                        source: root.resolveTrayIcon(unpinnedDelegate.modelData.icon)
                        asynchronous: true
                        visible: status === Image.Ready
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: root.fallbackTraySymbol(unpinnedDelegate.modelData)
                        font.pixelSize: 15
                        color: Appearance.textSecondary
                        visible: uIcon.source == "" || uIcon.status !== Image.Ready
                    }

                    MouseArea {
                        id: uMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: event => root.handleTrayClick(unpinnedDelegate.modelData, unpinnedDelegate, event.button)
                        onWheel: event => {
                            if (event.angleDelta.y !== 0)
                                unpinnedDelegate.modelData.scroll(event.angleDelta.y, false);
                        }
                    }
                }
            }
        }
    }

    // Always-visible Pinned Tray Items
    Repeater {
        model: root.pinned

        Item {
            id: pinnedDelegate
            required property var modelData
            readonly property bool isMenuTarget: ShellState.activePopout === "trayMenu" && ShellState.trayMenuItemId === modelData.id

            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 22
            implicitHeight: 22

            Rectangle {
                anchors.fill: parent
                radius: Appearance.fullRadius
                color: pinnedDelegate.isMenuTarget ? Appearance.primaryContainer : "transparent"
            }

            StateLayer {
                anchors.fill: parent
                radius: Appearance.fullRadius
                hovered: pMouse.containsMouse
                pressed: pMouse.pressed
            }

            Image {
                id: pIcon
                anchors.centerIn: parent
                width: 15
                height: 15
                sourceSize.width: 32
                sourceSize.height: 32
                smooth: true
                mipmap: true
                source: root.resolveTrayIcon(pinnedDelegate.modelData.icon)
                asynchronous: true
                visible: status === Image.Ready
            }

            MaterialIcon {
                anchors.centerIn: parent
                text: root.fallbackTraySymbol(pinnedDelegate.modelData)
                font.pixelSize: 15
                color: Appearance.textSecondary
                visible: pIcon.source == "" || pIcon.status !== Image.Ready
            }

            MouseArea {
                id: pMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: event => root.handleTrayClick(pinnedDelegate.modelData, pinnedDelegate, event.button)
                onWheel: event => {
                    if (event.angleDelta.y !== 0)
                        pinnedDelegate.modelData.scroll(event.angleDelta.y, false);
                }
            }
        }
    }
}
