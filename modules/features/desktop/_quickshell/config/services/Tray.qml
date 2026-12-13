pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray as Native
import qs.core

Singleton {
    id: root

    readonly property var hostObject: host.item
    readonly property var items: hostObject?.model ?? null
    readonly property var allItems: items?.values ?? []
    readonly property var pinnedItems: allItems.filter(item => props.pinnedIds.includes(item.id))
    readonly property var unpinnedItems: allItems.filter(item => !props.pinnedIds.includes(item.id))
    readonly property bool available: Config.trayEnabled && items !== null

    function findItem(id: string): var {
        return allItems.find(item => item.id === id) ?? null;
    }

    function activate(id: string): bool {
        const item = findItem(id);
        if (!item)
            return false;
        item.activate();
        return true;
    }

    function secondaryActivate(id: string): bool {
        const item = findItem(id);
        if (!item)
            return false;
        item.secondaryActivate();
        return true;
    }

    function pin(id: string): bool {
        if (!findItem(id) || props.pinnedIds.includes(id))
            return false;
        props.pinnedIds = props.pinnedIds.concat([id]);
        return true;
    }

    function unpin(id: string): bool {
        if (!props.pinnedIds.includes(id))
            return false;
        props.pinnedIds = props.pinnedIds.filter(itemId => itemId !== id);
        return true;
    }

    function togglePin(id: string): bool {
        return props.pinnedIds.includes(id) ? unpin(id) : pin(id);
    }

    function tooltip(id: string): string {
        const item = findItem(id);
        if (!item)
            return "";
        let result = item.tooltipTitle.length > 0 ? item.tooltipTitle : item.title;
        if (item.tooltipDescription.length > 0)
            result += " • " + item.tooltipDescription;
        return result;
    }

    PersistentProperties {
        id: props

        property list<string> pinnedIds: []
        reloadableId: "tray"
    }

    LazyLoader {
        id: host
        active: Config.trayEnabled

        component: Scope {
            readonly property var model: Native.SystemTray.items
        }
    }

    IpcHandler {
        target: "tray"

        function status(): string {
            return JSON.stringify({
                enabled: Config.trayEnabled,
                available: root.available,
                count: root.allItems.length,
                pinned: props.pinnedIds.length
            });
        }

        function list(): string {
            return JSON.stringify(root.allItems.map(item => ({
                    id: item.id,
                    title: item.title,
                    status: item.status,
                    category: item.category,
                    pinned: props.pinnedIds.includes(item.id),
                    hasMenu: item.hasMenu
                })));
        }

        function activate(id: string): bool {
            return root.activate(id);
        }

        function secondaryActivate(id: string): bool {
            return root.secondaryActivate(id);
        }

        function pin(id: string): bool {
            return root.pin(id);
        }

        function unpin(id: string): bool {
            return root.unpin(id);
        }

        function togglePin(id: string): bool {
            return root.togglePin(id);
        }
    }
}
