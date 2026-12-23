import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import qs.services
import qs.ui
import qs.ui.components

Scope {
    id: root

    WlSessionLock {
        id: sessionLock
        locked: Lock.locked

        WlSessionLockSurface {
            id: lockSurface
            color: Appearance.surfaceContainerLowest

            Item {
                id: container
                anchors.fill: parent

                property bool showPassword: false
                readonly property var weekdays: ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"]
                readonly property string fullDateText: Qt.formatDateTime(Time.date, "yyyy年M月d日") + " · " + weekdays[Time.date.getDay()]

                Component.onCompleted: Qt.callLater(() => pwdInput.forceActiveFocus())

                Connections {
                    target: Lock
                    function onAuthFailed() {
                        pwdInput.text = "";
                        pwdInput.forceActiveFocus();
                        shakeAnim.restart();
                    }
                    function onLockedChanged() {
                        if (Lock.locked) {
                            pwdInput.text = "";
                            Qt.callLater(() => pwdInput.forceActiveFocus());
                        }
                    }
                }

                // 1. Wallpaper Background + Gaussian Frosted Blur
                Image {
                    id: wallImage
                    anchors.fill: parent
                    source: Theme.wallpaper.length > 0 ? ("file://" + Theme.wallpaper) : ""
                    sourceSize.width: 1920
                    sourceSize.height: 1080
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: false
                }

                MultiEffect {
                    anchors.fill: parent
                    source: wallImage
                    visible: wallImage.status === Image.Ready
                    blurEnabled: true
                    blurMax: 64
                    blur: 0.85
                    saturation: -0.05
                }

                // Tonal Dimming Scrim
                Rectangle {
                    anchors.fill: parent
                    color: Qt.alpha(Appearance.surfaceContainerLowest, wallImage.status === Image.Ready ? 0.48 : 0.96)
                }

                // Catch clicks anywhere to restore focus to password field
                MouseArea {
                    anchors.fill: parent
                    onClicked: pwdInput.forceActiveFocus()
                }

                // 2. Top-Right Minimal Status Pill
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 24
                    anchors.rightMargin: 28
                    implicitWidth: statusRow.implicitWidth + 24
                    implicitHeight: 36
                    radius: 18
                    color: Appearance.popupBackground
                    border.width: 1
                    border.color: Appearance.popupBorder

                    Row {
                        id: statusRow
                        anchors.centerIn: parent
                        spacing: 10

                        MaterialIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "verified_user"
                            filled: true
                            font.pixelSize: 16
                            color: Appearance.primary
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Wayland Session Locked"
                            font.pixelSize: Appearance.fontSizeSmall
                            font.weight: Font.Medium
                            color: Appearance.textSecondary
                        }

                        Row {
                            visible: Resources.hasBattery
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3

                            MaterialIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: !Resources.usingBattery ? "battery_charging_full" : "battery_5_bar"
                                filled: true
                                font.pixelSize: 16
                                color: Appearance.tertiary
                            }

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Math.round(Resources.batteryLevel * 100) + "%"
                                font.family: Appearance.numberFontFamily
                                font.pixelSize: Appearance.fontSizeSmall
                                color: Appearance.textPrimary
                            }
                        }
                    }
                }

                // 3. Upper-Center Hero Clock & Date
                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: Math.round(parent.height * 0.16)
                    spacing: 4

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Time.time
                        font.family: Appearance.numberFontFamily
                        font.pixelSize: 88
                        font.weight: Font.Bold
                        color: Appearance.primary
                    }

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: container.fullDateText
                        font.pixelSize: 18
                        font.weight: Font.Medium
                        color: Appearance.textPrimary
                    }
                }

                // 4. Optional Now-Playing Media Capsule while Locked
                Rectangle {
                    visible: Players.available && Players.title.length > 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: authCard.top
                    anchors.bottomMargin: 20
                    implicitWidth: Math.min(380, mediaLockRow.implicitWidth + 24)
                    implicitHeight: 48
                    radius: 24
                    color: Appearance.popupBackground
                    border.width: 1
                    border.color: Appearance.popupBorder

                    RowLayout {
                        id: mediaLockRow
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        ClippingRectangle {
                            implicitWidth: 30
                            implicitHeight: 30
                            radius: 15
                            color: Appearance.primaryContainer

                            Image {
                                id: lockArt
                                anchors.fill: parent
                                source: Players.artUrl
                                sourceSize.width: 64
                                sourceSize.height: 64
                                fillMode: Image.PreserveAspectCrop
                                visible: status === Image.Ready
                            }

                            MaterialIcon {
                                anchors.centerIn: parent
                                visible: lockArt.status !== Image.Ready
                                text: "music_note"
                                font.pixelSize: 16
                                color: Appearance.textOnPrimaryContainer
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.maximumWidth: 230
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                text: Players.title
                                font.pixelSize: Appearance.fontSizeSmall
                                font.weight: Font.DemiBold
                                color: Appearance.textPrimary
                            }

                            StyledText {
                                Layout.fillWidth: true
                                visible: Players.artist.length > 0
                                text: Players.artist
                                font.pixelSize: 10
                                color: Appearance.textSecondary
                            }
                        }

                        IconButton {
                            size: 28
                            iconSize: 18
                            icon: Players.playing ? "pause" : "play_arrow"
                            filled: true
                            onClicked: Players.togglePlaying()
                        }

                        IconButton {
                            visible: Players.canGoNext
                            size: 28
                            iconSize: 18
                            icon: "skip_next"
                            filled: true
                            onClicked: Players.next()
                        }
                    }
                }

                // 5. Lower-Center Frosted Authentication Card
                Rectangle {
                    id: authCard

                    property real shakeOffset: 0

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: shakeOffset
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Math.round(parent.height * 0.14)
                    width: 364
                    height: authCol.implicitHeight + 40
                    radius: 28
                    color: Appearance.popupBackground
                    border.width: 1
                    border.color: Lock.errorMessage.length > 0 ? Qt.alpha(Appearance.error, 0.65) : Appearance.popupBorder

                    SequentialAnimation {
                        id: shakeAnim
                        NumberAnimation { target: authCard; property: "shakeOffset"; to: -14; duration: 45; easing.type: Easing.OutQuad }
                        NumberAnimation { target: authCard; property: "shakeOffset"; to: 14; duration: 75; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: authCard; property: "shakeOffset"; to: -9; duration: 65; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: authCard; property: "shakeOffset"; to: 6; duration: 55; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: authCard; property: "shakeOffset"; to: 0; duration: 45; easing.type: Easing.OutQuad }
                    }

                    ColumnLayout {
                        id: authCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 20
                        spacing: 14

                        // User Avatar & Identity
                        Column {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 6

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 58
                                height: 58
                                radius: 29
                                color: Appearance.primaryContainer
                                border.width: 2
                                border.color: Qt.alpha(Appearance.primary, 0.5)

                                MaterialIcon {
                                    anchors.centerIn: parent
                                    text: "person"
                                    filled: true
                                    font.pixelSize: 30
                                    color: Appearance.textOnPrimaryContainer
                                }
                            }

                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Lock.currentUser
                                font.pixelSize: Appearance.fontSizeLarge
                                font.weight: Font.Bold
                                color: Appearance.textPrimary
                            }
                        }

                        // Password Input Pill
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 46
                            radius: 23
                            color: Appearance.popupCard
                            border.width: pwdInput.activeFocus ? 1.5 : 1
                            border.color: Lock.errorMessage.length > 0
                                ? Appearance.error
                                : (pwdInput.activeFocus ? Appearance.primary : Appearance.outlineVariant)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 6
                                spacing: 8

                                MaterialIcon {
                                    text: Lock.authenticating ? "hourglass_top" : "lock"
                                    filled: true
                                    font.pixelSize: 18
                                    color: Lock.errorMessage.length > 0 ? Appearance.error : Appearance.primary
                                }

                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    StyledText {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: pwdInput.text.length === 0
                                        text: Lock.authenticating ? "正在验证密码..." : "输入密码解锁..."
                                        font.pixelSize: Appearance.fontSizeNormal
                                        color: Appearance.textMuted
                                    }

                                    TextInput {
                                        id: pwdInput
                                        anchors.fill: parent
                                        verticalAlignment: TextInput.AlignVCenter
                                        enabled: !Lock.authenticating
                                        focus: true
                                        echoMode: container.showPassword ? TextInput.Normal : TextInput.Password
                                        passwordCharacter: "•"
                                        color: Appearance.textPrimary
                                        selectionColor: Appearance.primaryContainer
                                        selectedTextColor: Appearance.textOnPrimaryContainer
                                        font.family: Appearance.fontFamily
                                        font.pixelSize: Appearance.fontSizeMedium
                                        clip: true

                                        Keys.onReturnPressed: Lock.authenticate(text)
                                        Keys.onEnterPressed: Lock.authenticate(text)
                                        Keys.onEscapePressed: text = ""
                                    }
                                }

                                IconButton {
                                    visible: pwdInput.text.length > 0
                                    size: 30
                                    iconSize: 17
                                    icon: container.showPassword ? "visibility_off" : "visibility"
                                    color: Appearance.textSecondary
                                    onClicked: {
                                        container.showPassword = !container.showPassword;
                                        pwdInput.forceActiveFocus();
                                    }
                                }

                                Rectangle {
                                    implicitWidth: 34
                                    implicitHeight: 34
                                    radius: 17
                                    color: pwdInput.text.length > 0 ? Appearance.primary : Appearance.pillBackground
                                    opacity: Lock.authenticating ? 0.5 : 1.0

                                    MaterialIcon {
                                        anchors.centerIn: parent
                                        text: "arrow_forward"
                                        font.pixelSize: 18
                                        color: pwdInput.text.length > 0 ? Appearance.textOnPrimary : Appearance.textMuted
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !Lock.authenticating && pwdInput.text.length > 0
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: Lock.authenticate(pwdInput.text)
                                    }
                                }
                            }
                        }

                        // Status / Error Feedback
                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: Lock.errorMessage.length > 0 ? Lock.errorMessage : "按 Enter 键解锁桌面"
                            font.pixelSize: Appearance.fontSizeTiny
                            font.weight: Lock.errorMessage.length > 0 ? Font.DemiBold : Font.Normal
                            color: Lock.errorMessage.length > 0 ? Appearance.error : Appearance.textMuted
                        }

                        // Bottom Quick Power / Sleep Action
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 10

                            ActionButton {
                                icon: "bedtime"
                                text: "睡眠"
                                onClicked: Session.execute("suspend")
                            }
                        }
                    }
                }
            }
        }
    }
}
