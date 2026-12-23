pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property bool available: true
    readonly property string current: Theme.wallpaper
    readonly property string mode: Theme.mode
    readonly property string scheme: Theme.scheme
    readonly property bool busy: listing.running || switching.running || debounce.running || pendingPath !== ""

    property string directory: Config.wallpaperDirectory
    property var files: []
    property string pendingPath: ""
    property string pendingMode: ""
    property string pendingScheme: ""
    property bool refreshPending: false
    property bool switchTimedOut: false
    property string lastError: ""

    function refresh(): bool {
        if (listing.running) {
            refreshPending = true;
            return true;
        }
        refreshPending = false;
        listing.command = [Config.executable("find"), directory, "-type", "f", "(", "-iname", "*.png", "-o", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.webp", "-o", "-iname", "*.gif", ")", "-print0"];
        listing.running = true;
        return true;
    }

    readonly property var availableSchemes: [
        { id: "scheme-tonal-spot", label: "柔和色调" },
        { id: "scheme-vibrant", label: "鲜艳活力" },
        { id: "scheme-expressive", label: "灵动撞色" },
        { id: "scheme-neutral", label: "极简微彩" },
        { id: "scheme-fidelity", label: "忠于原画" },
        { id: "scheme-monochrome", label: "纯粹黑白" }
    ]

    readonly property var indexedFiles: {
        const _rev = Pinyin.revision;
        return files.map(filePath => {
            const base = filePath.split("/").pop() ?? filePath;
            return {
                path: filePath,
                baseLower: base.toLowerCase(),
                tokens: Pinyin.ready ? Pinyin.tokenize(base) : []
            };
        });
    }

    function search(query: string): var {
        const q = (query || "").trim().toLowerCase();
        if (!q)
            return files;
        return indexedFiles.filter(item => {
            if (item.baseLower.includes(q))
                return true;
            return item.tokens.length > 0 && Pinyin.matchTokens(item.tokens, q) > 0;
        }).map(item => item.path);
    }

    function setWallpaperWithOptions(path: string, targetMode: string, targetScheme: string): bool {
        if (!path) {
            lastError = "Wallpaper path is empty";
            return false;
        }
        pendingPath = path;
        pendingMode = ["auto", "dark", "light"].includes(targetMode) ? targetMode : (mode || "auto");
        pendingScheme = targetScheme || scheme || "scheme-tonal-spot";
        debounce.restart();
        return true;
    }

    function applyThemeOptions(targetMode: string, targetScheme: string): bool {
        const activeWall = current || (files.length > 0 ? files[0] : "");
        if (!activeWall)
            return false;
        return setWallpaperWithOptions(activeWall, targetMode, targetScheme);
    }

    function setWallpaper(path: string): bool {
        return setWallpaperWithOptions(path, mode || "auto", scheme || "scheme-tonal-spot");
    }

    function randomize(): bool {
        if (!files.length) {
            lastError = "Wallpaper list is empty; call refresh first";
            return false;
        }
        return setWallpaper(files[Math.floor(Math.random() * files.length)]);
    }

    function start(): void {
        if (switching.running || !pendingPath)
            return;
        const arguments = [Config.executable("wallpaper-set"), pendingPath, pendingMode, pendingScheme];
        pendingPath = "";
        lastError = "";
        switching.command = arguments;
        switching.running = true;
        deadline.restart();
    }

    onDirectoryChanged: refresh()
    Component.onCompleted: refresh()

    Timer {
        id: debounce
        interval: 180
        onTriggered: root.start()
    }

    Timer {
        id: deadline
        interval: 125000
        onTriggered: {
            if (switching.running) {
                root.switchTimedOut = true;
                switching.signal(9);
            } else {
                root.lastError = "Wallpaper operation timed out";
            }
        }
    }

    Process {
        id: listing

        stdout: StdioCollector {
            id: listingOutput
        }

        onExited: (code, status) => {
            if (code === 0) {
                root.files = listingOutput.text.split("\u0000").filter(path => path.length > 0).sort();
                root.lastError = "";
            } else {
                root.lastError = "Unable to list wallpapers";
            }

            if (root.refreshPending) {
                root.refreshPending = false;
                Qt.callLater(root.refresh);
            }
        }
    }

    Process {
        id: switching

        stderr: StdioCollector {
            id: switchErrors
        }

        onExited: (code, status) => {
            deadline.stop();
            const timedOut = root.switchTimedOut;
            root.switchTimedOut = false;

            if (!root.pendingPath) {
                if (timedOut) {
                    root.lastError = "Wallpaper operation timed out";
                } else if (code !== 0) {
                    root.lastError = switchErrors.text.trim() || "Wallpaper operation failed";
                } else {
                    root.lastError = "";
                }
            }

            if (root.pendingPath && !debounce.running)
                Qt.callLater(root.start);
        }
    }

    IpcHandler {
        target: "wallpaper"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                current: root.current,
                mode: root.mode,
                scheme: root.scheme,
                count: root.files.length,
                busy: root.busy,
                error: root.lastError
            });
        }

        function list(): string {
            return JSON.stringify(root.files);
        }

        function refresh(): bool {
            return root.refresh();
        }

        function set(path: string): bool {
            return root.setWallpaper(path);
        }

        function random(): bool {
            return root.randomize();
        }
    }
}
