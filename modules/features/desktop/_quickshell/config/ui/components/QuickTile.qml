import QtQuick
import QtQuick.Layouts
import qs.ui

Rectangle {
    id: tile

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool hasDrawer: false
    property bool drawerOpen: false
    property bool tileEnabled: true

    signal toggled()
    signal expandClicked()

    Layout.fillWidth: true
    implicitHeight: 54
    radius: Appearance.cardRadius
    opacity: tileEnabled ? 1.0 : 0.42

    color: {
        if (active)
            return mainArea.containsMouse ? Qt.lighter(Appearance.primaryContainer, 1.08) : Appearance.primaryContainer;
        return mainArea.containsMouse ? Appearance.popupCardHover : Appearance.popupCard;
    }

    border.width: drawerOpen ? 1 : 0
    border.color: Appearance.primary

    Behavior on color {
        ColorAnimation {
            duration: Appearance.animFast
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 11
        anchors.rightMargin: tile.hasDrawer ? 6 : 11
        spacing: 9

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            RowLayout {
                anchors.fill: parent
                spacing: 9

                MaterialIcon {
                    text: tile.icon
                    filled: tile.active
                    font.pixelSize: 20
                    color: tile.active ? Appearance.textOnPrimaryContainer : Appearance.primary
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: tile.title
                        font.pixelSize: Appearance.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: tile.active ? Appearance.textOnPrimaryContainer : Appearance.textPrimary
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: tile.subtitle.length > 0
                        text: tile.subtitle
                        font.pixelSize: 10
                        color: tile.active ? Qt.alpha(Appearance.textOnPrimaryContainer, 0.8) : Appearance.textSecondary
                    }
                }
            }

            MouseArea {
                id: mainArea
                enabled: tile.tileEnabled
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: tile.toggled()
            }
        }

        Rectangle {
            visible: tile.hasDrawer
            width: 1
            height: 24
            color: tile.active ? Qt.alpha(Appearance.textOnPrimaryContainer, 0.22) : Qt.alpha(Appearance.outlineVariant, 0.45)
        }

        IconButton {
            visible: tile.hasDrawer
            enabled: tile.tileEnabled
            size: 28
            iconSize: 18
            icon: tile.drawerOpen ? "expand_less" : "chevron_right"
            color: tile.active ? Appearance.textOnPrimaryContainer : Appearance.textSecondary
            onClicked: tile.expandClicked()
        }
    }
}
