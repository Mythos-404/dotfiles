pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.ui

Singleton {
    id: root

    readonly property bool hyprActive: Hypr.available
    readonly property string backend: hyprActive ? "hyprland" : "wayland"
    readonly property bool supportsSpecialWorkspaces: hyprActive
    readonly property bool canLogout: hyprActive

    readonly property string focusedScreenName: {
        if (hyprActive && Hypr.focusedMonitorName.length > 0)
            return Hypr.focusedMonitorName;
        const activeTl = ToplevelManager.activeToplevel;
        if (activeTl && activeTl.screens && activeTl.screens.length > 0)
            return activeTl.screens[0].name;
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }

    readonly property var scratchpadDefs: [
        { key: "term", label: "Term", icon: "terminal", matchClass: "kitty-dropterm" },
        { key: "yazi", label: "Yazi", icon: "folder_open", matchClass: "kitty-yazi" },
        { key: "btop", label: "Btop", icon: "monitoring", matchClass: "kitty-btop" }
    ]

    function isScreenFocused(screen): bool {
        if (!screen)
            return false;
        if (Quickshell.screens.length <= 1)
            return true;
        return focusedScreenName === screen.name;
    }

    function isFullscreenOn(screen): bool {
        if (!screen)
            return false;
        if (hyprActive) {
            const monitor = Hypr.monitorFor(screen);
            const ws = monitor?.activeWorkspace ?? null;
            if (!ws)
                return false;
            return ws.toplevels.values.some(tl => (tl.lastIpcObject?.fullscreen ?? 0) > 1);
        }
        return ToplevelManager.toplevels.values.some(tl => tl.fullscreen && tl.screens.some(s => s.name === screen.name));
    }

    function activeWorkspaceNameFor(screen): string {
        if (!hyprActive)
            return "1";
        const monitor = screen ? Hypr.monitorFor(screen) : null;
        return monitor?.activeWorkspace?.name || Hypr.focusedWorkspaceName || "1";
    }

    function activeWindowFor(screen) {
        if (hyprActive) {
            const focusedHere = isScreenFocused(screen);
            let win = focusedHere ? Hypr.activeToplevel : null;
            if (!focusedHere && !win && screen) {
                const mon = Hypr.monitorFor(screen);
                const wsWins = mon?.activeWorkspace?.toplevels?.values ?? [];
                win = wsWins.length > 0 ? wsWins[0] : null;
            }
            const address = win?.address ?? "";
            const appId = win?.wayland?.appId || win?.lastIpcObject?.class || win?.lastIpcObject?.initialClass || "";
            const title = win?.title ?? "";
            return {
                hasWindow: win !== null && (appId.length > 0 || title.length > 0),
                focused: focusedHere && win !== null,
                address: address,
                appId: appId,
                title: title
            };
        }

        const tl = ToplevelManager.activeToplevel;
        const onScreen = tl && (!screen || tl.screens.length === 0 || tl.screens.some(s => s.name === screen.name));
        return {
            hasWindow: Boolean(onScreen),
            focused: Boolean(onScreen && tl.activated),
            address: onScreen ? String(tl) : "",
            appId: onScreen ? (tl.appId ?? "") : "",
            title: onScreen ? (tl.title ?? "") : ""
        };
    }

    function workspacesFor(screen) {
        if (!hyprActive) {
            const allTls = ToplevelManager.toplevels.values;
            const classes = [];
            for (const tl of allTls) {
                const cls = tl.appId ?? "";
                if (cls && !classes.includes(cls))
                    classes.push(cls);
            }
            return [{
                id: 1,
                name: "1",
                active: true,
                occupied: allTls.length > 0,
                urgent: false,
                windowCount: allTls.length,
                appClasses: classes
            }];
        }

        const monitor = screen ? Hypr.monitorFor(screen) : null;
        const activeId = monitor?.activeWorkspace?.id ?? Hypr.focusedWorkspace?.id ?? 1;
        const wsMap = {};

        for (const ws of Hypr.workspaces.values) {
            if (ws.id <= 0)
                continue;
            if (!screen || !ws.monitor || ws.monitor.name === screen.name || Quickshell.screens.length <= 1)
                wsMap[ws.id] = ws;
        }

        const winByWs = {};
        for (const tl of Hypr.toplevels.values) {
            const wsId = tl.workspace?.id ?? tl.lastIpcObject?.workspace?.id ?? 0;
            if (wsId <= 0)
                continue;
            if (!winByWs[wsId])
                winByWs[wsId] = [];
            winByWs[wsId].push(tl);
        }

        const idSet = {};
        for (let i = 1; i <= 5; i++)
            idSet[i] = true;
        if (activeId > 0)
            idSet[activeId] = true;
        for (const key of Object.keys(wsMap)) {
            const num = Number(key);
            const ws = wsMap[num];
            const count = (winByWs[num]?.length ?? 0) || (ws?.toplevels?.values?.length ?? 0);
            if (num > 0 && (count > 0 || num === activeId || ws?.urgent))
                idSet[num] = true;
        }

        const ids = Object.keys(idSet).map(Number).sort((a, b) => a - b);
        return ids.map(id => {
            const ws = wsMap[id] ?? null;
            const wins = winByWs[id] ?? ws?.toplevels?.values ?? [];
            const classes = [];
            for (const win of wins) {
                const cls = win?.wayland?.appId || win?.lastIpcObject?.class || win?.lastIpcObject?.initialClass || "";
                if (cls.length > 0 && !classes.includes(cls))
                    classes.push(cls);
            }
            const count = wins.length;
            return {
                id: id,
                name: ws?.name || String(id),
                active: id === activeId,
                occupied: count > 0,
                urgent: ws?.urgent ?? false,
                windowCount: count,
                appClasses: classes
            };
        });
    }

    function scratchpadsFor(screen) {
        if (!supportsSpecialWorkspaces)
            return [];

        const monitor = screen ? Hypr.monitorFor(screen) : Hypr.focusedMonitor;
        const openSpecialName = monitor?.lastIpcObject?.specialWorkspace?.name ?? "";
        const allTls = Hypr.toplevels.values;
        const allWs = Hypr.workspaces.values;

        const result = [];
        for (const def of scratchpadDefs) {
            const specialName = "special:" + def.key;
            const hasTl = allTls.some(tl => {
                const cls = tl?.lastIpcObject?.class || tl?.wayland?.appId || "";
                const wsName = tl?.workspace?.name || tl?.lastIpcObject?.workspace?.name || "";
                return cls === def.matchClass || wsName === specialName;
            });
            const hasWs = allWs.some(ws => ws.name === specialName && ws.toplevels.values.length > 0);
            if (hasTl || hasWs || openSpecialName === specialName) {
                result.push({
                    key: def.key,
                    label: def.label,
                    icon: def.icon,
                    active: openSpecialName === specialName
                });
            }
        }
        return result;
    }

    function focusWorkspace(target): bool {
        if (!hyprActive)
            return false;
        return Hypr.focusWorkspace(String(target));
    }

    function cycleWorkspace(step: int): bool {
        if (!hyprActive || step === 0)
            return false;
        return Hypr.focusWorkspace(step > 0 ? "e+1" : "e-1");
    }

    function toggleSpecial(name: string): bool {
        if (!supportsSpecialWorkspaces)
            return false;
        return Hypr.toggleSpecial(name);
    }

    function launchLauncher(): void {
        ShellState.toggleLauncher("apps");
    }

    function logout(): bool {
        if (!hyprActive)
            return false;
        Hypr.dispatch(Hypr.usingLua ? "hl.dsp.exit()" : "exit");
        return true;
    }
}
