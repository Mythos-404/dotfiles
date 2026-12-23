import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services
import qs.ui
import qs.ui.components

Item {
    id: root

    implicitWidth: 364
    implicitHeight: mainCol.implicitHeight + 28

    function formatSeconds(sec: real): string {
        if (!Number.isFinite(sec) || sec < 0)
            return "0:00";
        const total = Math.floor(sec);
        const mins = Math.floor(total / 60);
        const rem = total % 60;
        return mins + ":" + (rem < 10 ? "0" + rem : rem);
    }

    Binding {
        target: Players
        property: "monitorPosition"
        value: root.visible
    }

    ColumnLayout {
        id: mainCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 12

        // Multi-Player Source Switcher Pills
        RowLayout {
            visible: Players.list.length > 1
            Layout.fillWidth: true
            spacing: 6

            MaterialIcon {
                text: "speaker_group"
                font.pixelSize: 15
                color: Appearance.textSecondary
            }

            Repeater {
                model: Players.list

                Rectangle {
                    id: playerChip
                    required property var modelData
                    readonly property bool isCurrent: Players.active === modelData

                    implicitWidth: chipLabel.implicitWidth + 16
                    implicitHeight: 24
                    radius: Appearance.fullRadius
                    color: isCurrent ? Appearance.primaryContainer : (chipMouse.containsMouse ? Appearance.pillHover : Appearance.popupCard)

                    StyledText {
                        id: chipLabel
                        anchors.centerIn: parent
                        text: playerChip.modelData.identity || "Player"
                        font.pixelSize: Appearance.fontSizeTiny
                        font.weight: playerChip.isCurrent ? Font.DemiBold : Font.Normal
                        color: playerChip.isCurrent ? Appearance.textOnPrimaryContainer : Appearance.textSecondary
                    }

                    MouseArea {
                        id: chipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Players.setActive(playerChip.modelData)
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }
        }

        // Album Cover + Track Metadata Card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.max(96, metaRow.implicitHeight + 20)
            radius: Appearance.cardRadius
            color: Appearance.popupCard

            RowLayout {
                id: metaRow
                anchors.fill: parent
                anchors.margins: 10
                spacing: 12

                ClippingRectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 76
                    implicitHeight: 76
                    radius: 14
                    color: Appearance.primaryContainer

                    Image {
                        id: artImage
                        anchors.fill: parent
                        source: Players.artUrl
                        sourceSize.width: 256
                        sourceSize.height: 256
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        visible: artImage.status !== Image.Ready
                        text: "album"
                        filled: true
                        font.pixelSize: 34
                        color: Appearance.textOnPrimaryContainer
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 3

                    StyledText {
                        Layout.fillWidth: true
                        text: Players.title.length > 0 ? Players.title : "未在播放"
                        font.pixelSize: Appearance.fontSizeMedium
                        font.weight: Font.Bold
                        color: Appearance.textPrimary
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: Players.artist.length > 0
                        text: Players.artist
                        font.pixelSize: Appearance.fontSizeSmall
                        font.weight: Font.Medium
                        color: Appearance.primary
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: Players.album.length > 0
                        text: Players.album
                        font.pixelSize: Appearance.fontSizeTiny
                        color: Appearance.textMuted
                        elide: Text.ElideRight
                    }
                }
            }
        }

        // Interactive Seek Bar + Timestamps
        ColumnLayout {
            visible: Players.available && Players.length > 0
            Layout.fillWidth: true
            spacing: 2

            StyledSlider {
                Layout.fillWidth: true
                enabled: Players.canSeek && Players.length > 0
                value: Players.length > 0 ? Players.position / Players.length : 0
                stepSize: 0.03
                onMoved: newVal => Players.seek(newVal * Players.length)
            }

            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    text: root.formatSeconds(Players.position)
                    font.family: Appearance.numberFontFamily
                    font.pixelSize: Appearance.fontSizeTiny
                    color: Appearance.textSecondary
                }

                Item {
                    Layout.fillWidth: true
                }

                StyledText {
                    text: root.formatSeconds(Players.length)
                    font.family: Appearance.numberFontFamily
                    font.pixelSize: Appearance.fontSizeTiny
                    color: Appearance.textSecondary
                }
            }
        }

        // Transport Controls
        RowLayout {
            Layout.fillWidth: true
            spacing: 16

            Item {
                Layout.fillWidth: true
            }

            IconButton {
                size: 36
                iconSize: 22
                tonal: true
                enabled: Players.canGoPrevious
                icon: "skip_previous"
                filled: true
                onClicked: Players.previous()
            }

            Rectangle {
                implicitWidth: 64
                implicitHeight: 40
                radius: 20
                color: playMouse.containsMouse ? Qt.lighter(Appearance.primary, 1.07) : Appearance.primary
                scale: playMouse.pressed ? 0.93 : 1.0
                opacity: Players.canTogglePlaying ? 1.0 : 0.45

                Behavior on scale {
                    NumberAnimation {
                        duration: 90
                    }
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    text: Players.playing ? "pause" : "play_arrow"
                    filled: true
                    font.pixelSize: 24
                    color: Appearance.textOnPrimary
                }

                MouseArea {
                    id: playMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Players.togglePlaying()
                }
            }

            IconButton {
                size: 36
                iconSize: 22
                tonal: true
                enabled: Players.canGoNext
                icon: "skip_next"
                filled: true
                onClicked: Players.next()
            }

            Item {
                Layout.fillWidth: true
            }
        }
    }
}
