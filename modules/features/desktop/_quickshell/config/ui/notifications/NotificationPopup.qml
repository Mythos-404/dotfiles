import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.ui
import qs.ui.components

Rectangle {
    id: root

    required property var notification

    readonly property int notificationId: notification ? notification.notificationId : -1

    width: parent.width
    implicitHeight: content.implicitHeight + 20
    radius: Appearance.popupRadius
    color: Appearance.popupBackground
    border.width: 1
    border.color: Appearance.popupBorder

    HoverHandler {
        onHoveredChanged: {
            if (root.notificationId < 0)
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
        anchors.margins: 10
        spacing: 7

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Item {
                Layout.alignment: Qt.AlignTop
                implicitWidth: 30
                implicitHeight: 30

                Image {
                    id: appIcon

                    anchors.fill: parent
                    source: root.notification.appIcon ? Quickshell.iconPath(root.notification.appIcon) : ""
                    sourceSize.width: 30
                    sourceSize.height: 30
                    asynchronous: true
                    visible: status === Image.Ready
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "notifications"
                    font.pixelSize: 20
                    color: Appearance.textSecondary
                    visible: appIcon.status !== Image.Ready
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: root.notification.appName || "通知"
                    font.pixelSize: Appearance.fontSizeTiny
                    color: Appearance.textSecondary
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
                font.pixelSize: Appearance.fontSizeTiny
                color: Appearance.textSecondary
            }

            IconButton {
                Layout.alignment: Qt.AlignTop
                icon: "close"
                iconSize: Appearance.smallIconSize
                color: Appearance.textSecondary
                onClicked: Notifs.dismiss(root.notificationId)
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.notification.body
            font.pixelSize: Appearance.fontSizeSmall
            color: Appearance.textSecondary
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            textFormat: Text.StyledText
            onLinkActivated: link => Qt.openUrlExternally(link)
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            visible: root.notification.actions.length > 0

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
