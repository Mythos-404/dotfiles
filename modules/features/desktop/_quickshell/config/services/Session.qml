pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property bool available: true
    property bool busy: false
    property string lastError: ""
    property string operation: ""

    function execute(action: string): bool {
        if (action === "lock")
            return Lock.lock();
        if (busy || !["logout", "reboot", "poweroff", "suspend"].includes(action))
            return false;
        if (action === "logout" && !Compositor.canLogout)
            return false;

        operation = action;
        busy = true;
        lastError = "";

        if (action === "logout") {
            const ok = Compositor.logout();
            busy = false;
            return ok;
        } else {
            command.exec([Config.executable("systemctl"), action]);
        }
        return true;
    }

    Process {
        id: command

        stderr: StdioCollector {
            id: errors
        }

        onExited: (code, status) => {
            root.busy = false;
            root.lastError = code === 0 ? "" : errors.text.trim();
        }
    }

    IpcHandler {
        target: "session"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                busy: root.busy,
                operation: root.operation,
                error: root.lastError
            });
        }

        function execute(action: string): bool {
            return root.execute(action);
        }

        function logout(): bool {
            return root.execute("logout");
        }

        function reboot(): bool {
            return root.execute("reboot");
        }

        function poweroff(): bool {
            return root.execute("poweroff");
        }

        function suspend(): bool {
            return root.execute("suspend");
        }

        function lock(): bool {
            return Lock.lock();
        }
    }
}
