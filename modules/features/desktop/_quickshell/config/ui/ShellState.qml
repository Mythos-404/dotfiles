pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool barVisible: true
    property string activePopout: ""
    property string activeScreenName: ""
    readonly property bool notificationCenterOpen: activePopout === "notifications"

    // Unified Launcher / Clipboard / Wallpaper Picker state
    property bool launcherOpen: false
    property string launcherTab: "apps" // "apps" | "clipboard" | "wallpapers"

    // Collapsible system tray drawer & power confirmation state
    property bool trayDrawerOpen: false
    property bool controlPowerOpen: false

    // Active custom tray context menu state
    property var trayMenuHandle: null
    property string trayMenuItemId: ""
    property string trayMenuTitle: ""
    property real trayMenuAnchorX: 0

    // Anchors (X center coordinates in screen space) for dynamically positioning popouts
    property real mediaAnchorX: 0
    property real calendarAnchorX: 0

    function resolveScreenName(screenName: string): string {
        if (screenName && screenName.length > 0)
            return screenName;
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }

    function openLauncher(tab: string): void {
        const validTab = ["apps", "clipboard", "wallpapers"].includes(tab) ? tab : "apps";
        closePopout();
        launcherTab = validTab;
        launcherOpen = true;
    }

    function toggleLauncher(tab: string): void {
        const validTab = ["apps", "clipboard", "wallpapers"].includes(tab) ? tab : "apps";
        if (launcherOpen && launcherTab === validTab) {
            launcherOpen = false;
        } else {
            openLauncher(validTab);
        }
    }

    function closeLauncher(): void {
        launcherOpen = false;
    }

    function togglePopout(name: string, screenName: string): void {
        const targetScreen = resolveScreenName(screenName);
        if (activePopout === name && (activeScreenName === targetScreen || targetScreen === "")) {
            closePopout();
        } else {
            launcherOpen = false;
            trayMenuHandle = null;
            activeScreenName = targetScreen;
            activePopout = name;
        }
    }

    function openPopout(name: string, screenName: string): void {
        launcherOpen = false;
        trayMenuHandle = null;
        activeScreenName = resolveScreenName(screenName);
        activePopout = name;
    }

    function closePopout(): void {
        activePopout = "";
        trayMenuHandle = null;
        trayMenuItemId = "";
        controlPowerOpen = false;
    }

    function openTrayMenu(trayItem, anchorX: real, screenName: string): void {
        if (!trayItem || !trayItem.hasMenu || !trayItem.menu)
            return;
        const targetScreen = resolveScreenName(screenName);
        if (activePopout === "trayMenu" && trayMenuItemId === trayItem.id && activeScreenName === targetScreen) {
            closePopout();
            return;
        }
        launcherOpen = false;
        trayMenuHandle = trayItem.menu;
        trayMenuItemId = trayItem.id;
        trayMenuTitle = trayItem.tooltipTitle || trayItem.title || trayItem.id;
        trayMenuAnchorX = anchorX;
        activeScreenName = targetScreen;
        activePopout = "trayMenu";
    }

    IpcHandler {
        target: "bar"

        function status(): string {
            return JSON.stringify({
                visible: root.barVisible,
                activePopout: root.activePopout,
                activeScreen: root.activeScreenName,
                launcherOpen: root.launcherOpen,
                launcherTab: root.launcherTab,
                trayDrawerOpen: root.trayDrawerOpen
            });
        }

        function toggleBar(): void {
            root.barVisible = !root.barVisible;
            if (!root.barVisible)
                root.closePopout();
        }

        function setVisible(visible: bool): void {
            root.barVisible = visible;
            if (!visible)
                root.closePopout();
        }

        function toggle(popoutName: string): void {
            if (!["media", "calendar", "control", "notifications"].includes(popoutName))
                return;
            root.togglePopout(popoutName, "");
        }

        function close(): void {
            root.closePopout();
        }
    }

    IpcHandler {
        target: "launcher"

        function status(): string {
            return JSON.stringify({
                open: root.launcherOpen,
                tab: root.launcherTab
            });
        }

        function toggle(): void {
            root.toggleLauncher("apps");
        }

        function apps(): void {
            root.toggleLauncher("apps");
        }

        function clipboard(): void {
            root.toggleLauncher("clipboard");
        }

        function wallpapers(): void {
            root.toggleLauncher("wallpapers");
        }

        function open(tab: string): void {
            root.openLauncher(tab);
        }

        function close(): void {
            root.closeLauncher();
        }
    }
}
