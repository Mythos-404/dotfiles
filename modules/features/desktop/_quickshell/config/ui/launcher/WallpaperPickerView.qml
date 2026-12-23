import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.ui
import qs.ui.components

ColumnLayout {
    id: root

    required property string searchQuery

    property int selectedIndex: 0
    property string selectedMode: Theme.mode || "dark"
    property string selectedScheme: Theme.scheme || "scheme-tonal-spot"

    readonly property var filteredWallpapers: Wallpapers.search(searchQuery)

    spacing: 10

    onFilteredWallpapersChanged: {
        if (selectedIndex >= filteredWallpapers.length)
            selectedIndex = Math.max(0, filteredWallpapers.length - 1);
    }

    Connections {
        target: Theme
        function onModeChanged() {
            root.selectedMode = Theme.mode || "dark";
        }
        function onSchemeChanged() {
            root.selectedScheme = Theme.scheme || "scheme-tonal-spot";
        }
    }

    function cleanLabel(path: string): string {
        const base = path.split("/").pop() ?? path;
        return base.replace(/\.[^.]+$/, "");
    }

    function moveSelection(dx: int, dy: int): void {
        const count = filteredWallpapers.length;
        if (count === 0)
            return;
        const cols = 3;
        let next = selectedIndex + dx + dy * cols;
        next = Math.max(0, Math.min(count - 1, next));
        selectedIndex = next;
        grid.positionViewAtIndex(selectedIndex, GridView.Contain);
    }

    function activateSelected(): void {
        if (selectedIndex >= 0 && selectedIndex < filteredWallpapers.length) {
            Wallpapers.setWallpaperWithOptions(filteredWallpapers[selectedIndex], selectedMode, selectedScheme);
        }
    }

    // Matugen Palette Controls & Gallery Actions Row
    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        // Dark / Light Mode Chips
        Repeater {
            model: [
                { id: "dark", label: "深色", icon: "dark_mode" },
                { id: "light", label: "浅色", icon: "light_mode" },
                { id: "auto", label: "自动", icon: "auto_awesome" }
            ]

            Rectangle {
                id: modeChip
                required property var modelData
                readonly property bool isCurrent: root.selectedMode === modelData.id

                implicitWidth: modeRow.implicitWidth + 14
                implicitHeight: 26
                radius: 13
                color: isCurrent ? Appearance.secondaryContainer : (modeMouse.containsMouse ? Appearance.pillHover : Appearance.popupCard)

                Row {
                    id: modeRow
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modeChip.modelData.icon
                        filled: modeChip.isCurrent
                        font.pixelSize: 14
                        color: modeChip.isCurrent ? Appearance.textOnSecondaryContainer : Appearance.textSecondary
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modeChip.modelData.label
                        font.pixelSize: Appearance.fontSizeTiny
                        font.weight: modeChip.isCurrent ? Font.DemiBold : Font.Normal
                        color: modeChip.isCurrent ? Appearance.textOnSecondaryContainer : Appearance.textSecondary
                    }
                }

                MouseArea {
                    id: modeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selectedMode = modeChip.modelData.id;
                        Wallpapers.applyThemeOptions(root.selectedMode, root.selectedScheme);
                    }
                }
            }
        }

        Rectangle {
            width: 1
            height: 16
            color: Qt.alpha(Appearance.outlineVariant, 0.45)
        }

        // Matugen Scheme Chips
        Repeater {
            model: Wallpapers.availableSchemes

            Rectangle {
                id: schemeChip
                required property var modelData
                readonly property bool isCurrent: root.selectedScheme === modelData.id

                implicitWidth: schemeLbl.implicitWidth + 14
                implicitHeight: 26
                radius: 13
                color: isCurrent ? Appearance.primaryContainer : (schemeMouse.containsMouse ? Appearance.pillHover : Appearance.popupCard)

                StyledText {
                    id: schemeLbl
                    anchors.centerIn: parent
                    text: schemeChip.modelData.label
                    font.pixelSize: Appearance.fontSizeTiny
                    font.weight: schemeChip.isCurrent ? Font.DemiBold : Font.Normal
                    color: schemeChip.isCurrent ? Appearance.textOnPrimaryContainer : Appearance.textSecondary
                }

                MouseArea {
                    id: schemeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selectedScheme = schemeChip.modelData.id;
                        Wallpapers.applyThemeOptions(root.selectedMode, root.selectedScheme);
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
        }

        ActionButton {
            icon: Wallpapers.busy ? "hourglass_top" : "shuffle"
            text: Wallpapers.busy ? "切换中" : "随机"
            onClicked: {
                if (!Wallpapers.busy)
                    Wallpapers.randomize();
            }
        }

        IconButton {
            size: 26
            iconSize: 16
            tonal: true
            icon: "refresh"
            onClicked: Wallpapers.refresh()
        }
    }

    // Empty State
    Rectangle {
        visible: root.filteredWallpapers.length === 0
        Layout.fillWidth: true
        implicitHeight: 372
        radius: Appearance.cardRadius
        color: Appearance.popupCard

        Column {
            anchors.centerIn: parent
            spacing: 6

            MaterialIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "wallpaper"
                font.pixelSize: 34
                color: Appearance.textMuted
            }

            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Wallpapers.files.length === 0
                    ? ("壁纸目录为空：" + Wallpapers.directory)
                    : "没有找到匹配的壁纸"
                font.pixelSize: Appearance.fontSizeSmall
                color: Appearance.textSecondary
            }
        }
    }

    // 3-Column Thumbnail Gallery Grid
    GridView {
        id: grid
        visible: root.filteredWallpapers.length > 0
        Layout.fillWidth: true
        implicitHeight: 372
        cellWidth: Math.floor(width / 3)
        cellHeight: 146
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 292
        model: ScriptModel {
            values: root.filteredWallpapers
        }

        delegate: Item {
            id: cell
            required property string modelData
            required property int index

            readonly property bool isCurrent: Wallpapers.current === modelData
            readonly property bool isSelected: root.selectedIndex === index

            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: 5
                radius: 15
                color: Appearance.popupCard
                border.width: cell.isCurrent ? 2 : (cell.isSelected ? 2 : 1)
                border.color: cell.isCurrent ? Appearance.primary : (cell.isSelected ? Appearance.secondary : Qt.alpha(Appearance.outlineVariant, 0.35))
                scale: thumbMouse.pressed ? 0.97 : (thumbMouse.containsMouse ? 1.015 : 1.0)

                Behavior on scale {
                    NumberAnimation {
                        duration: 120
                        easing.type: Easing.OutCubic
                    }
                }

                ClippingRectangle {
                    anchors.fill: parent
                    anchors.margins: cell.isCurrent || cell.isSelected ? 2 : 1
                    radius: 13
                    color: Appearance.surfaceContainerLowest

                    Image {
                        id: thumbImg
                        anchors.fill: parent
                        source: "file://" + cell.modelData
                        sourceSize.width: 320
                        sourceSize.height: 180
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
                        opacity: status === Image.Ready ? 1.0 : 0.0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 150
                            }
                        }
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        visible: thumbImg.status !== Image.Ready
                        text: "image"
                        font.pixelSize: 26
                        color: Appearance.textMuted
                    }

                    // Active Current Wallpaper Badge
                    Rectangle {
                        visible: cell.isCurrent
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 7
                        implicitWidth: activeRow.implicitWidth + 12
                        implicitHeight: 20
                        radius: 10
                        color: Appearance.primary

                        Row {
                            id: activeRow
                            anchors.centerIn: parent
                            spacing: 3

                            MaterialIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "check"
                                font.pixelSize: 12
                                color: Appearance.textOnPrimary
                            }

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "当前"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: Appearance.textOnPrimary
                            }
                        }
                    }

                    // Bottom Frosted Filename Strip
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 26
                        color: Qt.alpha(Appearance.surfaceContainerLowest, 0.74)

                        StyledText {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.cleanLabel(cell.modelData)
                            font.pixelSize: 11
                            font.weight: cell.isCurrent ? Font.DemiBold : Font.Normal
                            color: Appearance.textPrimary
                            elide: Text.ElideRight
                        }
                    }
                }

                MouseArea {
                    id: thumbMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.selectedIndex = cell.index
                    onClicked: {
                        root.selectedIndex = cell.index;
                        Wallpapers.setWallpaperWithOptions(cell.modelData, root.selectedMode, root.selectedScheme);
                    }
                }
            }
        }
    }
}
