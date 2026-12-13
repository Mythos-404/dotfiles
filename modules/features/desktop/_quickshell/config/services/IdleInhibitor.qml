pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland as Wayland

Singleton {
    id: root

    readonly property bool available: true
    property alias enabled: props.enabled

    PersistentProperties {
        id: props

        property bool enabled
        reloadableId: "idleInhibitor"
    }

    Wayland.IdleInhibitor {
        enabled: props.enabled

        window: PanelWindow {
            implicitWidth: 0
            implicitHeight: 0
            color: "transparent"
            mask: Region {}
        }
    }

    IpcHandler {
        target: "idleInhibitor"

        function isEnabled(): bool {
            return props.enabled;
        }

        function toggle(): void {
            props.enabled = !props.enabled;
        }

        function enable(): void {
            props.enabled = true;
        }

        function disable(): void {
            props.enabled = false;
        }
    }
}
