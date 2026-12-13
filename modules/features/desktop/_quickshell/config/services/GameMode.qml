pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property bool available: Hypr.available
    readonly property bool busy: command.running
    property alias enabled: props.enabled
    property string lastError: ""
    property bool initialized: false

    function apply(): bool {
        if (!enabled || !Hypr.available)
            return false;

        if (Hypr.usingLua) {
            const script = 'hl.config({ animations = { enabled = false }, decoration = { shadow = { enabled = false }, blur = { enabled = false }, rounding = 0 }, general = { gaps_in = 0, gaps_out = 0, border_size = 1, allow_tearing = 1 } }); hl.exec_scheduled_prop_refresh_immediately()';
            command.exec([Config.executable("hyprctl"), "eval", script]);
        } else {
            const batch = [
                "keyword animations:enabled 0",
                "keyword decoration:shadow:enabled 0",
                "keyword decoration:blur:enabled 0",
                "keyword decoration:rounding 0",
                "keyword general:gaps_in 0",
                "keyword general:gaps_out 0",
                "keyword general:border_size 1",
                "keyword general:allow_tearing 1"
            ].join(";");
            command.exec([Config.executable("hyprctl"), "--batch", batch]);
        }
        return true;
    }

    function restore(): void {
        if (!Hypr.available)
            return;
        command.exec([Config.executable("hyprctl"), "reload"]);
    }

    PersistentProperties {
        id: props

        property bool enabled
        reloadableId: "gameMode"
    }

    Process {
        id: command

        stderr: StdioCollector {
            id: errors
        }

        onExited: (code, status) => {
            root.lastError = code === 0 ? "" : errors.text.trim();
        }
    }

    Connections {
        target: Hypr

        function onAvailableChanged() {
            if (root.available && root.enabled)
                root.apply();
        }

        function onConfigReloaded() {
            if (root.enabled)
                root.apply();
        }
    }

    onEnabledChanged: {
        if (!root.initialized)
            return;
        if (root.enabled)
            root.apply();
        else
            root.restore();
    }

    Component.onCompleted: {
        root.initialized = true;
        if (root.enabled)
            root.apply();
    }

    IpcHandler {
        target: "gameMode"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                enabled: root.enabled,
                busy: root.busy,
                error: root.lastError
            });
        }

        function isEnabled(): bool {
            return root.enabled;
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
