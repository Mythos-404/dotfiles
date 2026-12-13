pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property bool available: true
    readonly property bool busy: listProc.running || actionProc.running || debounce.running
    property var entries: []
    property string operation: ""
    property string lastError: ""
    property bool refreshPending: false

    function search(query: string): var {
        const needle = query.toLocaleLowerCase();
        return entries.filter(entry => entry.preview.toLocaleLowerCase().includes(needle));
    }

    function refresh(): bool {
        if (listProc.running || actionProc.running) {
            refreshPending = true;
            return true;
        }
        refreshPending = false;
        operation = "list";
        listProc.buffer = [];
        listProc.running = true;
        return true;
    }

    function operate(action: string, id: string): bool {
        if (actionProc.running || listProc.running || !["copy", "delete", "clear"].includes(action))
            return false;
        if (action !== "clear" && !/^\d+$/.test(id))
            return false;

        operation = action;
        lastError = "";
        if (action === "clear") {
            actionProc.command = [Config.executable("cliphist"), "wipe"];
        } else {
            actionProc.command = [Config.executable("clipboard-action"), action, id];
        }
        actionProc.running = true;
        return true;
    }

    function copy(id: string): bool {
        return operate("copy", id);
    }

    function remove(id: string): bool {
        return operate("delete", id);
    }

    function wipe(): bool {
        return operate("clear", "");
    }

    Component.onCompleted: refresh()

    Connections {
        target: Quickshell

        function onClipboardTextChanged() {
            debounce.restart();
        }
    }

    Timer {
        id: debounce
        interval: 200
        onTriggered: root.refresh()
    }

    Process {
        id: listProc
        property list<string> buffer: []
        command: [Config.executable("cliphist"), "list"]

        stdout: SplitParser {
            onRead: line => listProc.buffer.push(line)
        }

        onExited: (code, status) => {
            if (code === 0) {
                root.entries = listProc.buffer.filter(line => /^\d+\t/.test(line)).map(line => {
                    const separator = line.indexOf("\t");
                    const preview = line.slice(separator + 1);
                    return {
                        id: line.slice(0, separator),
                        preview: preview,
                        isImage: /\[\[\s*binary data/.test(preview)
                    };
                });
                root.lastError = "";
            } else {
                root.lastError = "Unable to read clipboard history";
            }

            if (root.refreshPending) {
                root.refreshPending = false;
                Qt.callLater(root.refresh);
            }
        }
    }

    Process {
        id: actionProc

        stderr: StdioCollector {
            id: actionErrors
        }

        onExited: (code, status) => {
            if (code !== 0) {
                root.lastError = actionErrors.text.trim() || "Clipboard operation failed";
            } else {
                root.lastError = "";
                if (root.operation === "delete" || root.operation === "clear")
                    Qt.callLater(root.refresh);
            }

            if (root.refreshPending) {
                root.refreshPending = false;
                Qt.callLater(root.refresh);
            }
        }
    }

    IpcHandler {
        target: "cliphist"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                busy: root.busy,
                count: root.entries.length,
                error: root.lastError
            });
        }

        function list(): string {
            return JSON.stringify(root.entries);
        }

        function search(query: string): string {
            return JSON.stringify(root.search(query));
        }

        function refresh(): bool {
            return root.refresh();
        }

        function copy(id: string): bool {
            return root.copy(id);
        }

        function remove(id: string): bool {
            return root.remove(id);
        }

        function wipe(): bool {
            return root.wipe();
        }
    }
}
