pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property var fallbackColors: ({
            primary: "#d0bcff",
            on_primary: "#381e72",
            primary_container: "#4f378b",
            on_primary_container: "#eaddff",
            secondary: "#ccc2dc",
            on_secondary: "#332d41",
            secondary_container: "#4a4458",
            on_secondary_container: "#e8def8",
            tertiary: "#efb8c8",
            on_tertiary: "#492532",
            tertiary_container: "#633b48",
            on_tertiary_container: "#ffd8e4",
            error: "#f2b8b5",
            on_error: "#601410",
            error_container: "#8c1d18",
            on_error_container: "#f9dedc",
            background: "#141218",
            on_background: "#e6e0e9",
            surface: "#141218",
            on_surface: "#e6e0e9",
            surface_variant: "#49454f",
            on_surface_variant: "#cac4d0",
            outline: "#938f99",
            outline_variant: "#49454f",
            shadow: "#000000",
            scrim: "#000000",
            inverse_surface: "#e6e0e9",
            inverse_on_surface: "#313033",
            inverse_primary: "#6750a4",
            surface_dim: "#141218",
            surface_bright: "#3b383e",
            surface_container_lowest: "#0f0d13",
            surface_container_low: "#1d1b20",
            surface_container: "#211f26",
            surface_container_high: "#2b2930",
            surface_container_highest: "#36343b",
            surface_tint: "#d0bcff",
            primary_fixed: "#eaddff",
            primary_fixed_dim: "#d0bcff",
            on_primary_fixed: "#21005d",
            on_primary_fixed_variant: "#4f378b",
            secondary_fixed: "#e8def8",
            secondary_fixed_dim: "#ccc2dc",
            on_secondary_fixed: "#1d192b",
            on_secondary_fixed_variant: "#4a4458",
            tertiary_fixed: "#ffd8e4",
            tertiary_fixed_dim: "#efb8c8",
            on_tertiary_fixed: "#31111d",
            on_tertiary_fixed_variant: "#633b48"
        })

    property var colors: fallbackColors
    property string mode: "dark"
    property string scheme: "scheme-tonal-spot"
    property string wallpaper: ""
    property bool generated: false
    property bool cacheAvailable: false
    property bool borderPending: false
    property string lastError: ""

    readonly property bool available: true
    readonly property bool light: mode === "light"
    readonly property bool busy: borderProc.running
    readonly property color primary: colors.primary
    readonly property color surface: colors.surface
    readonly property color surfaceContainer: colors.surface_container
    readonly property color surfaceContainerHigh: colors.surface_container_high
    readonly property color outline: colors.outline
    readonly property color error: colors.error

    function load(text: string): bool {
        try {
            const theme = JSON.parse(text);
            if (theme.version !== 1 || !["dark", "light"].includes(theme.mode) || !theme.wallpaper || !theme.colors)
                throw new Error("Invalid theme metadata");

            const merged = Object.assign({}, fallbackColors, theme.colors);
            for (const role of Object.keys(fallbackColors)) {
                if (!/^#[0-9a-fA-F]{6}$/.test(merged[role]))
                    throw new Error("Invalid color role: " + role);
            }

            colors = merged;
            mode = theme.mode;
            scheme = theme.scheme ?? "scheme-tonal-spot";
            wallpaper = theme.wallpaper;
            generated = true;
            cacheAvailable = true;
            lastError = "";
            reapplyBorder();
            return true;
        } catch (exception) {
            lastError = "Invalid theme cache; keeping the previous palette";
            return false;
        }
    }

    function reload(): void {
        cache.reload();
    }

    function reapplyBorder(): bool {
        if (!generated || !Hypr.available)
            return false;

        const color = colors.primary.slice(1) + "ff";
        const command = Hypr.usingLua ? [Config.executable("hyprctl"), "eval", 'hl.config({ general = { col = { active_border = "rgba(' + color + ')" } } }); hl.exec_scheduled_prop_refresh_immediately()'] : [Config.executable("hyprctl"), "keyword", "general:col.active_border", "rgba(" + color + ")"];

        if (borderProc.running) {
            borderPending = true;
            return true;
        }

        borderPending = false;
        borderProc.command = command;
        borderProc.running = true;
        return true;
    }

    FileView {
        id: cache
        path: Paths.theme
        preload: true
        watchChanges: true
        printErrors: false

        onFileChanged: reload()

        onLoaded: {
            root.cacheAvailable = true;
            root.load(text());
        }

        onLoadFailed: {
            root.cacheAvailable = false;
            root.lastError = "Theme cache unavailable; using the previous or built-in palette";
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: !root.cacheAvailable
        onTriggered: cache.reload()
    }

    Connections {
        target: Hypr

        function onAvailableChanged() {
            root.reapplyBorder();
        }
        function onUsingLuaChanged() {
            root.reapplyBorder();
        }
        function onConfigReloaded() {
            root.reapplyBorder();
        }
    }

    Process {
        id: borderProc

        stderr: StdioCollector {
            id: borderErrors
        }

        onExited: (code, status) => {
            root.lastError = code === 0 ? "" : borderErrors.text.trim();
            if (root.borderPending)
                Qt.callLater(root.reapplyBorder);
        }
    }

    IpcHandler {
        target: "theme"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                generated: root.generated,
                mode: root.mode,
                scheme: root.scheme,
                wallpaper: root.wallpaper,
                error: root.lastError
            });
        }

        function colors(): string {
            return JSON.stringify(root.colors);
        }

        function reload(): void {
            root.reload();
        }

        function reapplyBorder(): bool {
            return root.reapplyBorder();
        }
    }
}
