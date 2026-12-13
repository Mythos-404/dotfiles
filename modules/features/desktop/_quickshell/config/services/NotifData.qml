import QtQuick
import Quickshell
import Quickshell.Services.Notifications

QtObject {
    id: root

    property Notification notification
    property int notificationId: 0
    property int idOffset: 0
    property bool popup: false
    property bool closed: false
    property bool read: false
    property bool timeoutPaused: false
    property date time: new Date()
    property string summary: ""
    property string body: ""
    property string appName: ""
    property string appIcon: ""
    property string image: ""
    property int urgency: NotificationUrgency.Normal
    property real expireTimeout: 5000
    property bool resident: false
    property bool isTransient: false
    property bool hasActionIcons: false
    property var hints: ({})
    property var actions: []

    signal changed()

    readonly property bool active: notification !== null && !closed
    readonly property bool expires: active && !resident && expireTimeout !== 0 && urgency !== NotificationUrgency.Critical

    function update(): void {
        const source = notification;
        if (!source)
            return;
        notificationId = source.id + idOffset;
        summary = source.summary;
        body = source.body;
        appName = source.appName;
        appIcon = source.appIcon;
        image = source.image;
        urgency = source.urgency;
        expireTimeout = source.expireTimeout;
        resident = source.resident;
        isTransient = source.transient;
        hasActionIcons = source.hasActionIcons;
        hints = source.hints;
        actions = (source.actions ?? []).map(action => ({
                identifier: action.identifier,
                text: action.text
            }));
        if (active && expires && !timeoutPaused)
            expiryTimer.restart();
    }

    function pauseTimeout(): void {
        timeoutPaused = true;
    }

    function resumeTimeout(): void {
        timeoutPaused = false;
    }

    function invoke(identifier: string): bool {
        const action = notification?.actions.find(item => item.identifier === identifier);
        if (!action)
            return false;
        action.invoke();
        read = true;
        changed();
        return true;
    }

    function markRead(): void {
        if (!read) {
            read = true;
            changed();
        }
    }

    function dismiss(): bool {
        if (closed)
            return true;
        closed = true;
        popup = false;
        read = true;
        const source = notification;
        notification = null;
        source?.dismiss();
        changed();
        return true;
    }

    function close(): bool {
        return dismiss();
    }

    function serializable(): var {
        return {
            notificationId: notificationId,
            time: time.getTime(),
            summary: summary,
            body: body,
            appName: appName,
            appIcon: appIcon,
            image: image,
            urgency: urgency,
            expireTimeout: expireTimeout,
            resident: resident,
            transient: isTransient,
            read: read
        };
    }

    Component.onCompleted: update()

    readonly property Connections conn: Connections {
        target: root.notification

        function onSummaryChanged() { root.update(); root.changed(); }
        function onBodyChanged() { root.update(); root.changed(); }
        function onAppNameChanged() { root.update(); root.changed(); }
        function onAppIconChanged() { root.update(); root.changed(); }
        function onImageChanged() { root.update(); root.changed(); }
        function onUrgencyChanged() { root.update(); root.changed(); }
        function onExpireTimeoutChanged() { root.update(); root.changed(); }
        function onResidentChanged() { root.update(); root.changed(); }
        function onTransientChanged() { root.update(); root.changed(); }
        function onHasActionIconsChanged() { root.update(); root.changed(); }
        function onHintsChanged() { root.update(); root.changed(); }
        function onActionsChanged() { root.update(); root.changed(); }

        function onClosed() {
            if (root.closed)
                return;
            root.closed = true;
            root.popup = false;
            root.read = true;
            root.notification = null;
            root.changed();
        }
    }

    readonly property Timer expiryTimer: Timer {
        running: root.expires && !root.timeoutPaused
        interval: root.expireTimeout > 0 ? root.expireTimeout : 5000
        repeat: false
        onTriggered: {
            if (root.isTransient) {
                root.dismiss();
                return;
            }
            root.popup = false;
            root.changed();
        }
    }
}
