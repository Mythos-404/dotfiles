import QtQuick
import qs.services
import qs.ui
import qs.ui.components

Item {
    id: root

    required property var screen

    readonly property var rawPads: Compositor.scratchpadsFor(root.screen)
    property var pads: []
    property string padsSig: ""

    function syncPads(): void {
        const sig = JSON.stringify(rawPads);
        if (sig !== padsSig) {
            padsSig = sig;
            pads = rawPads;
        }
    }

    Component.onCompleted: syncPads()
    onRawPadsChanged: syncPads()

    readonly property bool shown: pads.length > 0

    visible: shown
    implicitWidth: shown ? row.implicitWidth + 2 : 0
    implicitHeight: Appearance.pillHeight

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        Repeater {
            model: root.pads

            Rectangle {
                id: badge
                required property var modelData

                readonly property bool isOpen: modelData.active

                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: badgeRow.implicitWidth + 12
                implicitHeight: 24
                width: implicitWidth
                height: 24
                radius: Appearance.fullRadius
                scale: mouse.pressed ? 0.94 : 1.0

                color: {
                    if (isOpen)
                        return Appearance.tertiaryContainer;
                    return mouse.containsMouse ? Appearance.pillHover : Appearance.pillBackground;
                }

                border.width: isOpen ? 1 : 0
                border.color: Qt.alpha(Appearance.tertiary, 0.55)

                Behavior on color {
                    ColorAnimation {
                        duration: Appearance.animFast
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: 90
                    }
                }

                Row {
                    id: badgeRow
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: badge.modelData.icon
                        filled: badge.isOpen
                        font.pixelSize: 14
                        color: badge.isOpen ? Appearance.textOnTertiaryContainer : Appearance.tertiary
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: badge.modelData.label
                        font.pixelSize: Appearance.fontSizeTiny
                        font.weight: badge.isOpen ? Font.DemiBold : Font.Medium
                        color: badge.isOpen ? Appearance.textOnTertiaryContainer : Appearance.textSecondary
                    }
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Compositor.toggleSpecial(badge.modelData.key)
                }
            }
        }

        Rectangle {
            visible: root.shown
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 14
            color: Qt.alpha(Appearance.outlineVariant, 0.5)
        }
    }
}
