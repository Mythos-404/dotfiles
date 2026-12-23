import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.ui
import qs.ui.components

Rectangle {
    id: root

    required property var notification
    property bool inCenter: false

    readonly property int notificationId: notification ? notification.notificationId : -1

    implicitWidth: 368
    width: parent ? parent.width : 368
    implicitHeight: content.implicitHeight + 22
    radius: inCenter ? Appearance.cardRadius : Appearance.popupRadius
    color: inCenter ? Appearance.popupCard : Appearance.popupBackground
    border.width: inCenter ? 0 : 1
    border.color: Appearance.popupBorder

    HoverHandler {
        onHoveredChanged: {
            if (root.notificationId < 0 || root.inCenter)
                return;
            if (hovered)
                Notifs.pauseTimeout(root.notificationId);
            else
                Notifs.resumeTimeout(root.notificationId);
        }
    }

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.margins: 11
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 9

            Rectangle {
                Layout.alignment: Qt.AlignTop
                implicitWidth: 30
                implicitHeight: 30
                radius: 9
                color: Appearance.pillBackground

                Image {
                    id: appIcon
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    source: {
                        const raw = root.notification.appIcon || "";
                        if (!raw)
                            return "";
                        if (raw.startsWith("image://icon/")) {
                            const name = decodeURIComponent(raw.slice("image://icon/".length).split("?")[0]);
                            return Quickshell.iconPath(name, true) || "";
                        }
                        if (raw.startsWith("image://") || raw.startsWith("/") || raw.startsWith("file://"))
                            return raw;
                        return Quickshell.iconPath(raw, true) || "";
                    }
                    sourceSize.width: 40
                    sourceSize.height: 40
                    asynchronous: true
                    visible: status === Image.Ready
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "notifications"
                    filled: true
                    font.pixelSize: 16
                    color: Appearance.primary
                    visible: appIcon.status !== Image.Ready
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: root.notification.appName || "系统通知"
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: Appearance.primary
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.notification.summary
                    font.pixelSize: Appearance.fontSizeNormal
                    font.weight: Font.DemiBold
                    color: Appearance.textPrimary
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignTop
                text: Qt.formatDateTime(root.notification.time, "HH:mm")
                font.family: Appearance.numberFontFamily
                font.pixelSize: 10
                color: Appearance.textMuted
            }

            IconButton {
                Layout.alignment: Qt.AlignTop
                size: 22
                icon: "close"
                iconSize: 15
                color: Appearance.textSecondary
                onClicked: {
                    if (root.inCenter && !root.notification.active)
                        Notifs.remove(root.notificationId);
                    else
                        Notifs.dismiss(root.notificationId);
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.notification.body
            font.pixelSize: Appearance.fontSizeSmall
            color: Appearance.textSecondary
            wrapMode: Text.Wrap
            maximumLineCount: root.inCenter ? 5 : 3
            elide: Text.ElideRight
            textFormat: Text.StyledText
            onLinkActivated: link => Qt.openUrlExternally(link)
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            visible: root.notification.active && root.notification.actions.length > 0

            Repeater {
                model: root.notification.actions

                ActionButton {
                    required property var modelData
                    text: modelData.text
                    onClicked: Notifs.invoke(root.notificationId, modelData.identifier)
                }
            }

            Item {
                Layout.fillWidth: true
            }
        }
    }
}
