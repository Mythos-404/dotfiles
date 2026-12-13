pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property bool available: Config.updatesEnabled && Config.updateCommand.length > 0
    readonly property bool checking: checkProc.running
    property int count: 0
    property string lastError: ""
    property date lastChecked: new Date(0)

    function refresh(): void {
        if (!available || checkProc.running)
            return;
        checkProc.command = [Config.executable("bash"), "-c", Config.updateCommand];
        checkProc.running = true;
    }

    Component.onCompleted: {
        if (available)
            refresh();
    }

    Timer {
        interval: 3600000
        repeat: true
        running: root.available
        onTriggered: root.refresh()
    }

    Process {
        id: checkProc

        stdout: StdioCollector {
            id: output
        }

        stderr: StdioCollector {
            id: errors
        }

        onExited: (code, status) => {
            if (code !== 0) {
                root.lastError = errors.text.trim() || "Update check failed";
                return;
            }
            const match = output.text.match(/\d+/);
            root.count = match ? Number(match[0]) : 0;
            root.lastChecked = new Date();
            root.lastError = "";
        }
    }

    IpcHandler {
        target: "updates"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                checking: root.checking,
                count: root.count,
                lastChecked: root.lastChecked.getTime(),
                error: root.lastError
            });
        }

        function refresh(): void {
            root.refresh();
        }
    }
}
