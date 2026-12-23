pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.core

Singleton {
    id: root

    property list<NotifData> list: []
    readonly property var active: list.filter(item => item.active)
    readonly property var history: list.filter(item => !item.active)
    readonly property var popups: active.filter(item => item.popup)
    readonly property int unreadCount: active.filter(item => !item.read).length
    readonly property var groups: buildGroups(root.active)
    readonly property var popupGroups: buildGroups(root.popups)
    readonly property var server: host.item
    readonly property bool available: Config.notificationsEnabled && server !== null
    readonly property alias dnd: props.dnd

    property int idOffset: 0
    property bool popupInhibited: false
    property bool loaded: false

    signal popupRequested(var item)

    function buildGroups(items: var): var {
        const grouped = {};
        for (const item of items) {
            const key = item.appName || "unknown";
            if (!grouped[key]) {
                grouped[key] = {
                    appName: key,
                    appIcon: item.appIcon,
                    notifications: [],
                    time: 0
                };
            }
            grouped[key].notifications.push(item);
            grouped[key].time = Math.max(grouped[key].time, item.time.getTime());
        }
        return Object.keys(grouped).map(key => grouped[key]).sort((a, b) => b.time - a.time);
    }

    function extractSyncTag(hintsObj: var): string {
        if (!hintsObj)
            return "";
        return String(
            hintsObj["x-canonical-private-synchronous"]
            ?? hintsObj["x-dunst-stack-tag"]
            ?? hintsObj["synchronous"]
            ?? hintsObj["private-synchronous"]
            ?? ""
        ).trim();
    }

    function isEphemeralOsdNotification(summaryText: string, appNameText: string, isTransientFlag: bool, hintsObj: var): bool {
        const tag = extractSyncTag(hintsObj).toLowerCase();
        if (["volume", "audio", "mic", "microphone", "brightness", "backlight", "osd"].includes(tag))
            return true;
        const sum = (summaryText || "").trim();
        if (isTransientFlag && /^(volume\s*:|mic\s+(on|off|muted|unmuted)|brightness\s*:)/i.test(sum))
            return true;
        if (/^volume\s*:\s*(\d+%|muted)$/i.test(sum) || /^mic\s+(on|off)$/i.test(sum))
            return true;
        return false;
    }

    function handleNotification(notification: Notification): void {
        if (isEphemeralOsdNotification(notification.summary, notification.appName, notification.transient, notification.hints)) {
            // Native OsdOverlay already handles volume/mic/brightness; silently drop redundant OSD notifications
            notification.tracked = false;
            return;
        }

        const syncTag = extractSyncTag(notification.hints);
        notification.tracked = true;
        const item = notifComponent.createObject(root, {
            notification: notification,
            idOffset: root.idOffset,
            popup: !root.dnd && !root.popupInhibited && !notification.lastGeneration,
            time: new Date(),
            read: false
        });
        if (!item)
            return;
        item.changed.connect(root.requestSave);

        // Replace existing notification with matching synchronous stack tag instead of flooding
        const filtered = root.list.filter(existing => {
            if (existing.notificationId === item.notificationId)
                return false;
            if (syncTag.length > 0 && extractSyncTag(existing.hints) === syncTag && existing.appName === item.appName) {
                if (existing.active)
                    existing.dismiss();
                return false;
            }
            return true;
        });

        root.list = [item].concat(filtered);
        root.requestSave();
        if (item.popup)
            root.popupRequested(item);
    }

    function requestSave(): void {
        trimHistory();
        if (loaded)
            saveTimer.restart();
    }

    function trimHistory(): void {
        const limit = 100;
        let closed = 0;
        const next = [];
        for (const item of root.list) {
            if (!item.active) {
                if (closed >= limit)
                    continue;
                closed++;
            }
            next.push(item);
        }
        root.list = next;
    }

    function dismiss(id: int): bool {
        const item = root.list.find(entry => entry.notificationId === id && entry.active) ?? root.list.find(entry => entry.notificationId === id);
        if (!item)
            return false;
        item.dismiss();
        root.requestSave();
        return true;
    }

    function invoke(id: int, actionId: string): bool {
        const item = root.active.find(entry => entry.notificationId === id);
        return item ? item.invoke(actionId) : false;
    }

    function markRead(id: int): bool {
        const item = root.active.find(entry => entry.notificationId === id);
        if (!item)
            return false;
        item.markRead();
        return true;
    }

    function markAllRead(): void {
        for (const item of root.active)
            item.markRead();
    }

    function remove(id: int): bool {
        const item = root.list.find(entry => entry.notificationId === id);
        if (!item)
            return false;
        if (item.active)
            item.dismiss();
        root.list = root.list.filter(entry => entry !== item);
        root.requestSave();
        return true;
    }

    function dismissAll(): void {
        for (const item of root.active.slice())
            item.dismiss();
        root.requestSave();
    }

    function clearHistory(): void {
        root.list = root.list.filter(item => item.active);
        root.requestSave();
    }

    function clearAll(): void {
        for (const item of root.active.slice())
            item.dismiss();
        root.list = [];
        root.requestSave();
    }

    function clear(): void {
        root.clearAll();
    }

    function hidePopups(): void {
        for (const item of root.popups.slice())
            item.popup = false;
    }

    function timeoutNotification(id: int): bool {
        const item = root.active.find(entry => entry.notificationId === id);
        if (!item)
            return false;
        item.popup = false;
        return true;
    }

    function pauseTimeout(id: int): bool {
        const item = root.active.find(entry => entry.notificationId === id);
        if (!item)
            return false;
        item.pauseTimeout();
        return true;
    }

    function resumeTimeout(id: int): bool {
        const item = root.active.find(entry => entry.notificationId === id);
        if (!item)
            return false;
        item.resumeTimeout();
        return true;
    }

    function setDnd(value: bool): void {
        props.dnd = value;
    }

    function toggleDnd(): void {
        props.dnd = !props.dnd;
    }

    function serialize(): string {
        return JSON.stringify(root.list.map(item => item.serializable()));
    }

    function restore(text: string): void {
        try {
            const data = JSON.parse(text);
            const restored = [];
            for (const entry of data) {
                if (isEphemeralOsdNotification(entry.summary ?? "", entry.appName ?? "", entry.transient ?? false, null))
                    continue;
                const item = notifComponent.createObject(root, {
                    notificationId: entry.notificationId ?? 0,
                    time: new Date(entry.time ?? Date.now()),
                    summary: entry.summary ?? "",
                    body: entry.body ?? "",
                    appName: entry.appName ?? "",
                    appIcon: entry.appIcon ?? "",
                    image: entry.image ?? "",
                    urgency: entry.urgency ?? NotificationUrgency.Normal,
                    expireTimeout: entry.expireTimeout ?? 0,
                    resident: entry.resident ?? false,
                    isTransient: entry.transient ?? false,
                    read: entry.read ?? false,
                    closed: true,
                    popup: false
                });
                if (!item)
                    continue;
                item.changed.connect(root.requestSave);
                restored.push(item);
            }
            root.list = restored.concat(root.list);
            root.trimHistory();
            let maxId = root.idOffset;
            for (const item of root.list)
                maxId = Math.max(maxId, item.notificationId);
            root.idOffset = maxId;
        } catch (exception) {
            root.lastError = "Invalid notification history";
        }
    }

    property string lastError: ""

    PersistentProperties {
        id: props

        property bool dnd
        reloadableId: "notifications"
    }

    LazyLoader {
        id: host
        active: Config.notificationsEnabled && root.loaded

        component: NotificationServer {
            keepOnReload: false
            bodySupported: true
            bodyMarkupSupported: true
            bodyHyperlinksSupported: true
            bodyImagesSupported: true
            actionsSupported: true
            imageSupported: true
            persistenceSupported: true

            onNotification: notification => root.handleNotification(notification)
        }
    }

    FileView {
        id: storage
        path: Paths.notifs
        printErrors: false

        onLoaded: {
            root.restore(text());
            root.loaded = true;
        }

        onLoadFailed: error => {
            root.loaded = true;
            if (error === FileViewError.FileNotFound)
                Qt.callLater(() => storage.setText(root.serialize()));
        }
    }

    Timer {
        id: saveTimer
        interval: 250
        onTriggered: storage.setText(root.serialize())
    }

    Component {
        id: notifComponent
        NotifData {}
    }

    IpcHandler {
        target: "notifs"

        function status(): string {
            return JSON.stringify({
                enabled: Config.notificationsEnabled,
                available: root.available,
                dnd: root.dnd,
                active: root.active.length,
                unread: root.unreadCount,
                history: root.history.length,
                error: root.lastError
            });
        }

        function list(): string {
            return JSON.stringify(root.list.map(item => ({
                    id: item.notificationId,
                    appName: item.appName,
                    summary: item.summary,
                    body: item.body,
                    active: item.active,
                    popup: item.popup,
                    read: item.read,
                    urgency: item.urgency,
                    time: item.time.getTime()
                })));
        }

        function dismiss(id: int): bool {
            return root.dismiss(id);
        }

        function remove(id: int): bool {
            return root.remove(id);
        }

        function dismissAll(): void {
            root.dismissAll();
        }

        function clearHistory(): void {
            root.clearHistory();
        }

        function clearAll(): void {
            root.clearAll();
        }

        function clear(): void {
            root.clearAll();
        }

        function hidePopups(): void {
            root.hidePopups();
        }

        function timeoutNotification(id: int): bool {
            return root.timeoutNotification(id);
        }

        function pauseTimeout(id: int): bool {
            return root.pauseTimeout(id);
        }

        function resumeTimeout(id: int): bool {
            return root.resumeTimeout(id);
        }

        function invoke(id: int, actionId: string): bool {
            return root.invoke(id, actionId);
        }

        function markRead(id: int): bool {
            return root.markRead(id);
        }

        function markAllRead(): void {
            root.markAllRead();
        }

        function setDnd(value: bool): void {
            root.setDnd(value);
        }

        function toggleDnd(): void {
            root.toggleDnd();
        }
    }
}
