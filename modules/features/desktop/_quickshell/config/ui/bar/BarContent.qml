import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.ui
import qs.ui.bar.modules
import qs.ui.components

Item {
    id: root

    required property var screen

    readonly property alias leftIsland: leftIslandBox
    readonly property alias mediaIsland: mediaIslandBox
    readonly property alias workspacesIsland: workspacesIslandBox
    readonly property alias telemetryIsland: telemetryIslandBox
    readonly property alias rightIsland: rightIslandBox

    readonly property bool hasMedia: Players.available && Players.title.length > 0
    readonly property bool isActiveScreen: ShellState.activeScreenName === root.screen.name

    // Left Island: Launcher + Active Window + Scratchpad Badges
    FloatingIsland {
        id: leftIslandBox

        anchors.left: parent.left
        anchors.leftMargin: Appearance.barMarginX
        anchors.top: parent.top
        anchors.topMargin: Appearance.barMarginTop
        spacing: Appearance.smallSpacing

        IconButton {
            icon: "apps"
            size: Appearance.pillHeight
            iconSize: Appearance.iconSize
            tonal: true
            active: ShellState.launcherOpen
            color: Appearance.primary
            onClicked: ShellState.toggleLauncher("apps")
            onRightClicked: ShellState.togglePopout("control", root.screen.name)
        }

        Scratchpads {
            screen: root.screen
        }

        ActiveWindow {
            screen: root.screen
            maxTitleWidth: Math.round(Math.max(150, Math.min(230, root.screen.width * 0.075)))
        }
    }

    // Center-Left Wing Island: MPRIS Media Capsule (smoothly collapses to 0 when idle)
    FloatingIsland {
        id: mediaIslandBox

        anchors.right: workspacesIslandBox.left
        anchors.rightMargin: Appearance.islandSpacing
        anchors.top: parent.top
        anchors.topMargin: Appearance.barMarginTop
        shown: root.hasMedia
        paddingX: 5
        contentAlignment: Qt.AlignRight

        onXChanged: {
            if (shown)
                ShellState.mediaAnchorX = x + width / 2;
        }
        onWidthChanged: {
            if (shown)
                ShellState.mediaAnchorX = x + width / 2;
        }

        Media {
            screen: root.screen
            maxTrackWidth: Math.max(100, Math.min(190, root.screen.width * 0.08))
            onToggleRequested: {
                ShellState.mediaAnchorX = mediaIslandBox.x + mediaIslandBox.width / 2;
                ShellState.togglePopout("media", root.screen.name);
            }
        }
    }

    // Center Core Island: Strictly Centered Morphing Workspaces
    FloatingIsland {
        id: workspacesIslandBox

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Appearance.barMarginTop
        paddingX: 8
        contentAlignment: Qt.AlignHCenter

        Workspaces {
            screen: root.screen
        }
    }

    // Center-Right Wing Island: CPU/RAM Circular Gauges + Encrypted Weather Pill
    FloatingIsland {
        id: telemetryIslandBox

        anchors.left: workspacesIslandBox.right
        anchors.leftMargin: Appearance.islandSpacing
        anchors.top: parent.top
        anchors.topMargin: Appearance.barMarginTop
        paddingX: 5

        onXChanged: ShellState.calendarAnchorX = x + width / 2
        onWidthChanged: ShellState.calendarAnchorX = x + width / 2

        BarGroup {
            padding: 8
            spacing: Appearance.smallSpacing
            subtle: true
            interactive: true
            active: root.isActiveScreen && ShellState.activePopout === "calendar"
            onClicked: {
                ShellState.calendarAnchorX = telemetryIslandBox.x + telemetryIslandBox.width / 2;
                ShellState.togglePopout("calendar", root.screen.name);
            }

            ResourceStats {}

            Rectangle {
                visible: weatherPill.shown
                width: 3
                height: 3
                radius: 1.5
                color: Appearance.outlineVariant
                Layout.alignment: Qt.AlignVCenter
            }

            WeatherPill {
                id: weatherPill
            }
        }
    }

    // Right Island: Collapsible Tray + Quick Status + Clock/Notifications + Power
    FloatingIsland {
        id: rightIslandBox

        anchors.right: parent.right
        anchors.rightMargin: Appearance.barMarginX
        anchors.top: parent.top
        anchors.topMargin: Appearance.barMarginTop
        spacing: Appearance.tinySpacing
        contentAlignment: Qt.AlignRight

        TrayItems {
            screen: root.screen
        }

        StatusIcons {
            screen: root.screen
        }

        Clock {
            screen: root.screen
        }

        IconButton {
            icon: "power_settings_new"
            size: Appearance.pillHeight
            iconSize: Appearance.smallIconSize + 1
            tonal: true
            color: Appearance.error
            active: root.isActiveScreen && ShellState.activePopout === "control" && ShellState.controlPowerOpen
            activeBackground: Appearance.errorContainer
            activeColor: Appearance.textOnErrorContainer
            onClicked: {
                if (root.isActiveScreen && ShellState.activePopout === "control") {
                    ShellState.controlPowerOpen = !ShellState.controlPowerOpen;
                } else {
                    ShellState.controlPowerOpen = true;
                    ShellState.openPopout("control", root.screen.name);
                }
            }
        }
    }
}
