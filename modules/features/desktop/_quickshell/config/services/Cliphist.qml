pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property bool available: true
    readonly property bool busy: listProc.running || actionProc.running || debounce.running
    readonly property string thumbDir: Paths.cache + "/cliphist-thumbs"

    property var entries: []
    property var readyThumbs: ({})
    property string operation: ""
    property string lastActionId: ""
    property string lastError: ""
    property bool refreshPending: false
    property bool thumbPending: false

    readonly property string thumbDecodeScript: [
        "export PATH=\"$PATH:/run/current-system/sw/bin\"",
        "thumb_dir=\"$1\"",
        "cliphist_bin=\"$2\"",
        "shift 2",
        "umask 077",
        "mkdir -p \"$thumb_dir\" || exit 1",
        "for spec in \"$@\"; do",
        "  id=\"${spec%%:*}\"",
        "  fname=\"${spec#*:}\"",
        "  case \"$id\" in",
        "    ''|*[!0-9]*) continue ;;",
        "  esac",
        "  dest=\"$thumb_dir/$fname\"",
        "  if [ ! -s \"$dest\" ]; then",
        "    tmp=\"$dest.tmp.$$\"",
        "    if printf '%s' \"$id\" | \"$cliphist_bin\" decode > \"$tmp\" 2>/dev/null && [ -s \"$tmp\" ]; then",
        "      mv -f \"$tmp\" \"$dest\"",
        "    else",
        "      rm -f \"$tmp\"",
        "    fi",
        "  fi",
        "  if [ -s \"$dest\" ]; then",
        "    printf '%s\\n' \"$id\"",
        "  fi",
        "done"
    ].join("\n")

    readonly property string thumbCleanScript: [
        "export PATH=\"$PATH:/run/current-system/sw/bin\"",
        "thumb_dir=\"$1\"",
        "target_id=\"$2\"",
        "[ -d \"$thumb_dir\" ] || exit 0",
        "if [ \"$target_id\" = \"*\" ]; then",
        "  rm -rf -- \"$thumb_dir\"",
        "elif [ -n \"$target_id\" ]; then",
        "  rm -f -- \"$thumb_dir/$target_id\" \"$thumb_dir/$target_id\".*",
        "fi"
    ].join("\n")

    function search(query: string): var {
        const needle = query.toLocaleLowerCase();
        return entries.filter(entry => entry.preview.toLocaleLowerCase().includes(needle));
    }

    function ensureThumbnails(list: var): void {
        const targets = (list ?? []).filter(entry => entry.isImage).slice(0, 40);
        if (targets.length === 0)
            return;
        if (thumbProc.running) {
            thumbPending = true;
            return;
        }
        thumbPending = false;
        thumbProc.readyIds = [];
        thumbProc.command = [
            Config.executable("bash"),
            "-c",
            thumbDecodeScript,
            "cliphist-thumbs",
            thumbDir,
            Config.executable("cliphist")
        ].concat(targets.map(entry => entry.id + ":" + entry.thumbFile));
        thumbProc.running = true;
    }

    function cleanThumbnails(targetId: string): void {
        if (!targetId)
            return;
        if (targetId === "*") {
            readyThumbs = ({});
        } else if (readyThumbs[targetId]) {
            const next = Object.assign({}, readyThumbs);
            delete next[targetId];
            readyThumbs = next;
        }
        if (!cleanProc.running) {
            cleanProc.command = [
                Config.executable("bash"),
                "-c",
                thumbCleanScript,
                "cliphist-clean",
                thumbDir,
                targetId
            ];
            cleanProc.running = true;
        }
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
        lastActionId = id;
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
                const parsed = listProc.buffer.filter(line => /^\d+\t/.test(line)).map(line => {
                    const separator = line.indexOf("\t");
                    const id = line.slice(0, separator);
                    const preview = line.slice(separator + 1);
                    const isImage = /^\[\[\s*binary data\b/i.test(preview);
                    let imageFormat = "";
                    let imageSize = "";
                    let imageDims = "";
                    let ext = "";
                    if (isImage) {
                        const m = preview.match(/^\[\[\s*binary data\s+([0-9.]+\s*[A-Za-z]+)\s+([a-zA-Z0-9]+)(?:\s+(\d+x\d+))?\s*\]\]/);
                        if (m) {
                            imageSize = m[1];
                            imageFormat = m[2].toUpperCase();
                            imageDims = m[3] || "";
                            const fmtLower = m[2].toLowerCase();
                            if (["png", "jpg", "jpeg", "webp", "gif", "bmp", "svg", "tiff", "ico", "avif"].includes(fmtLower))
                                ext = "." + (fmtLower === "jpeg" ? "jpg" : fmtLower);
                        }
                    }
                    const thumbFile = isImage ? (id + ext) : "";
                    return {
                        id: id,
                        preview: preview,
                        cleanPreview: isImage ? preview : preview.replace(/[\r\n\t]+/g, " ").trim(),
                        isImage: isImage,
                        imageFormat: imageFormat || (isImage ? "IMG" : ""),
                        imageSize: imageSize,
                        imageDims: imageDims,
                        thumbFile: thumbFile,
                        thumbPath: isImage ? (root.thumbDir + "/" + thumbFile) : ""
                    };
                });
                root.entries = parsed;
                root.lastError = "";
                root.ensureThumbnails(parsed);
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
        id: thumbProc
        property list<string> readyIds: []

        stdout: SplitParser {
            onRead: line => {
                const trimmed = line.trim();
                if (trimmed.length > 0)
                    thumbProc.readyIds.push(trimmed);
            }
        }

        onExited: (code, status) => {
            if (thumbProc.readyIds.length > 0) {
                const next = Object.assign({}, root.readyThumbs);
                let changed = false;
                for (let i = 0; i < thumbProc.readyIds.length; i++) {
                    const id = thumbProc.readyIds[i];
                    if (!next[id]) {
                        next[id] = true;
                        changed = true;
                    }
                }
                if (changed)
                    root.readyThumbs = next;
            }
            if (root.thumbPending) {
                root.thumbPending = false;
                Qt.callLater(() => root.ensureThumbnails(root.entries));
            }
        }
    }

    Process {
        id: cleanProc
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
                if (root.operation === "clear") {
                    root.cleanThumbnails("*");
                    Qt.callLater(root.refresh);
                } else if (root.operation === "delete") {
                    root.cleanThumbnails(root.lastActionId);
                    Qt.callLater(root.refresh);
                }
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
