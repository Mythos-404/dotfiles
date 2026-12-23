import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.ui
import qs.ui.bar

PanelWindow {
    id: root

    required property var screen

    screen: root.screen
    visible: ShellState.barVisible && !Compositor.isFullscreenOn(root.screen)
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Appearance.barExclusiveZone
    exclusiveZone: visible ? Appearance.barExclusiveZone : 0
    color: "transparent"

    WlrLayershell.namespace: "quickshell:bar"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region {
        Region {
            item: barContent.leftIsland
            radius: Appearance.islandRadius
        }
        Region {
            item: barContent.mediaIsland
            radius: Appearance.islandRadius
        }
        Region {
            item: barContent.workspacesIsland
            radius: Appearance.islandRadius
        }
        Region {
            item: barContent.telemetryIsland
            radius: Appearance.islandRadius
        }
        Region {
            item: barContent.rightIsland
            radius: Appearance.islandRadius
        }
    }

    BackgroundEffect.blurRegion: Region {
        Region {
            item: barContent.leftIsland
            radius: Appearance.islandRadius
        }
        Region {
            item: barContent.mediaIsland
            radius: Appearance.islandRadius
        }
        Region {
            item: barContent.workspacesIsland
            radius: Appearance.islandRadius
        }
        Region {
            item: barContent.telemetryIsland
            radius: Appearance.islandRadius
        }
        Region {
            item: barContent.rightIsland
            radius: Appearance.islandRadius
        }
    }

    BarContent {
        id: barContent
        anchors.fill: parent
        screen: root.screen
    }
}
