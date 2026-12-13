pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.core

Singleton {
    id: root

    readonly property var monitors: Hyprland.monitors
    readonly property var workspaces: Hyprland.workspaces
    readonly property var toplevels: Hyprland.toplevels
    readonly property var activeToplevel: Hyprland.activeToplevel
    readonly property var focusedWorkspace: Hyprland.focusedWorkspace
    readonly property var focusedMonitor: Hyprland.focusedMonitor
    readonly property var screens: Quickshell.screens
    readonly property bool usingLua: Hyprland.usingLua
    readonly property string activeWindowTitle: activeToplevel?.title ?? ""
    readonly property string focusedWorkspaceName: focusedWorkspace?.name ?? ""
    readonly property string focusedMonitorName: focusedMonitor?.name ?? ""
    readonly property bool available: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== "" && monitors.values.length > 0

    signal configReloaded()

    function monitorFor(screen: var): var {
        return Hyprland.monitorFor(screen);
    }

    function dispatch(request: string): void {
        Hyprland.dispatch(request);
    }

    function focusWorkspace(name: string): bool {
        if (!available || !name.trim())
            return false;
        dispatch(usingLua ? "hl.dsp.focus({ workspace = " + JSON.stringify(name) + " })" : "workspace " + name);
        return true;
    }

    function focusWindow(address: string): bool {
        const window = toplevels.values.find(item => item.address === address);
        if (!window?.wayland)
            return false;
        window.wayland.activate();
        return true;
    }

    function toggleSpecial(name: string): bool {
        if (!available || !name.trim())
            return false;
        dispatch(usingLua ? "hl.dsp.workspace.toggle_special(" + JSON.stringify(name) + ")" : "togglespecialworkspace " + name);
        return true;
    }

    function refresh(): void {
        Hyprland.refreshMonitors();
        Hyprland.refreshWorkspaces();
        Hyprland.refreshToplevels();
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            const name = event.name;
            if (name === "configreloaded") {
                root.configReloaded();
                return;
            }
            if (name.endsWith("v2"))
                return;

            if (["workspace", "moveworkspace", "activespecial", "focusedmon"].includes(name)) {
                Hyprland.refreshWorkspaces();
                Hyprland.refreshMonitors();
            } else if (["openwindow", "closewindow", "movewindow"].includes(name)) {
                Hyprland.refreshToplevels();
                Hyprland.refreshWorkspaces();
            } else if (name.includes("mon")) {
                Hyprland.refreshMonitors();
            } else if (name.includes("workspace")) {
                Hyprland.refreshWorkspaces();
            } else if (name.includes("window") || name.includes("group") || ["pin", "fullscreen", "changefloatingmode", "minimize"].includes(name)) {
                Hyprland.refreshToplevels();
            }
        }
    }

    IpcHandler {
        target: "hypr"

        function status(): string {
            return JSON.stringify({
                available: root.available,
                usingLua: root.usingLua,
                monitors: root.monitors.values.map(monitor => ({
                    name: monitor.name,
                    id: monitor.id,
                    focused: monitor.focused
                })),
                workspaces: root.workspaces.values.map(workspace => ({
                    id: workspace.id,
                    name: workspace.name,
                    focused: workspace.focused
                })),
                activeWindow: {
                    title: root.activeWindowTitle,
                    address: root.activeToplevel?.address ?? ""
                }
            });
        }

        function dispatch(request: string): void {
            root.dispatch(request);
        }

        function focusWorkspace(name: string): bool {
            return root.focusWorkspace(name);
        }

        function focusWindow(address: string): bool {
            return root.focusWindow(address);
        }

        function toggleSpecial(name: string): bool {
            return root.toggleSpecial(name);
        }

        function refresh(): void {
            root.refresh();
        }
    }
}
