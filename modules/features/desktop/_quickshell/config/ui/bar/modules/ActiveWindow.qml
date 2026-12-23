import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui
import qs.ui.components

Item {
    id: root

    required property var screen
    property real maxTitleWidth: 220

    readonly property var liveInfo: Compositor.activeWindowFor(root.screen)

    // Stabilized atomic display state: merges asynchronous activewindow + refreshToplevels IPC bursts
    // into a single commit while hugging real text width without mid-animation re-eliding jitter.
    property bool shownHasWindow: false
    property string shownAddress: ""
    property string shownAppId: ""
    property string shownTitle: ""

    readonly property string appPretty: {
        if (!shownHasWindow)
            return "Workspace";
        const name = AppIcons.prettyName(shownAppId);
        return name.length > 0 ? name : "Application";
    }
    readonly property string iconSrc: shownHasWindow ? AppIcons.iconSource(shownAppId) : ""
    readonly property string displayTitle: {
        if (!shownHasWindow)
            return "Desktop · " + Compositor.activeWorkspaceNameFor(root.screen);
        return shownTitle.length > 0 ? shownTitle : appPretty;
    }

    function sanitizeTitle(raw: string): string {
        return (raw || "").replace(/[\r\n\t]+/g, " ").trim();
    }

    function commitLiveWindow(): void {
        const info = root.liveInfo;
        if (!info.hasWindow)
            return;
        root.shownHasWindow = true;
        root.shownAddress = info.address || "";
        root.shownAppId = info.appId || "";
        root.shownTitle = root.sanitizeTitle(info.title);
    }

    function syncFromLive(): void {
        if (liveInfo.hasWindow) {
            emptySettleTimer.stop();
            // Same focused window updating its own title in-place: update text directly without icon/focus churn
            if (shownHasWindow && liveInfo.address.length > 0 && liveInfo.address === shownAddress) {
                switchSettleTimer.stop();
                if (liveInfo.appId.length > 0 && liveInfo.appId !== shownAppId)
                    shownAppId = liveInfo.appId;
                const clean = sanitizeTitle(liveInfo.title);
                if (clean !== shownTitle)
                    shownTitle = clean;
                return;
            }
            // Window-to-window or desktop-to-window focus switch: coalesce IPC bursts into one atomic commit
            switchSettleTimer.interval = liveInfo.appId.length > 0 ? 24 : 45;
            switchSettleTimer.restart();
        } else {
            switchSettleTimer.stop();
            emptySettleTimer.restart();
        }
    }

    Component.onCompleted: {
        if (liveInfo.hasWindow)
            commitLiveWindow();
    }

    onLiveInfoChanged: syncFromLive()

    Timer {
        id: switchSettleTimer
        interval: 24
        onTriggered: {
            if (root.liveInfo.hasWindow)
                root.commitLiveWindow();
            else
                emptySettleTimer.restart();
        }
    }

    Timer {
        id: emptySettleTimer
        interval: 75
        onTriggered: {
            if (!root.liveInfo.hasWindow) {
                root.shownHasWindow = false;
                root.shownAddress = "";
                root.shownAppId = "";
                root.shownTitle = "";
            }
        }
    }

    TextMetrics {
        id: appMetrics
        font.family: Appearance.fontFamily
        font.pixelSize: 10
        font.weight: Font.DemiBold
        text: root.appPretty
    }

    TextMetrics {
        id: titleMetrics
        font.family: Appearance.fontFamily
        font.pixelSize: Appearance.fontSizeSmall
        font.weight: Font.Medium
        text: root.displayTitle
    }

    readonly property int desiredTextWidth: Math.min(
        Math.floor(root.maxTitleWidth),
        Math.max(46, Math.ceil(Math.max(appMetrics.width, appMetrics.advanceWidth, titleMetrics.width, titleMetrics.advanceWidth)) + 4)
    )
    readonly property int targetWidth: 24 + 8 + desiredTextWidth + 4

    Layout.fillWidth: false
    Layout.minimumWidth: targetWidth
    Layout.preferredWidth: targetWidth
    Layout.maximumWidth: targetWidth
    implicitWidth: targetWidth
    implicitHeight: Appearance.pillHeight

    // App icon badge
    Rectangle {
        id: iconBadge
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        height: 24
        radius: 8
        color: root.shownHasWindow ? Appearance.pillBackground : Qt.alpha(Appearance.primaryContainer, 0.45)

        Behavior on color {
            ColorAnimation {
                duration: Appearance.animFast
            }
        }

        Image {
            id: winIcon
            anchors.centerIn: parent
            width: 16
            height: 16
            sourceSize.width: 32
            sourceSize.height: 32
            smooth: true
            mipmap: false
            cache: true
            asynchronous: false
            source: root.iconSrc
            visible: root.shownHasWindow && root.iconSrc.length > 0 && status === Image.Ready
        }

        MaterialIcon {
            anchors.centerIn: parent
            visible: !winIcon.visible
            text: root.shownHasWindow ? AppIcons.fallbackSymbol(root.shownAppId) : "space_dashboard"
            filled: !root.shownHasWindow
            font.pixelSize: 15
            color: root.shownHasWindow ? Appearance.primary : Appearance.textOnPrimaryContainer
        }
    }

    Column {
        anchors.left: iconBadge.right
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: root.desiredTextWidth
        spacing: -2

        StyledText {
            width: parent.width
            maximumLineCount: 1
            text: root.appPretty
            font.pixelSize: 10
            font.weight: Font.DemiBold
            color: root.shownHasWindow ? Appearance.primary : Appearance.textMuted
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            maximumLineCount: 1
            text: root.displayTitle
            font.pixelSize: Appearance.fontSizeSmall
            font.weight: Font.Medium
            color: root.shownHasWindow ? Appearance.textPrimary : Appearance.textSecondary
            elide: Text.ElideRight
        }
    }
}
