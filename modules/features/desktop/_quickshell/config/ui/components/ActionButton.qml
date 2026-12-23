import QtQuick
import QtQuick.Layouts
import qs.ui

Rectangle {
    id: root

    property string text: ""
    property string icon: ""
    property bool primary: false
    property bool danger: false

    signal clicked()

    implicitWidth: row.implicitWidth + 20
    implicitHeight: 28
    radius: Appearance.fullRadius
    scale: mouse.pressed ? 0.96 : 1.0

    color: {
        if (danger)
            return mouse.containsMouse ? Appearance.error : Appearance.errorContainer;
        if (primary)
            return mouse.containsMouse ? Qt.lighter(Appearance.primary, 1.08) : Appearance.primary;
        return mouse.containsMouse ? Appearance.pillHover : Appearance.pillBackground;
    }

    border.width: (primary || danger) ? 0 : 1
    border.color: Qt.alpha(Appearance.outlineVariant, 0.4)

    Behavior on color {
        ColorAnimation {
            duration: Appearance.animFast
        }
    }

    Behavior on scale {
        NumberAnimation {
            duration: 100
            easing.type: Easing.OutCubic
        }
    }

    readonly property color contentColor: {
        if (danger)
            return mouse.containsMouse ? Appearance.textOnError : Appearance.textOnErrorContainer;
        if (primary)
            return Appearance.textOnPrimary;
        return Appearance.textPrimary;
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 5

        MaterialIcon {
            visible: root.icon.length > 0
            text: root.icon
            font.pixelSize: Appearance.smallIconSize
            color: root.contentColor
        }

        StyledText {
            visible: root.text.length > 0
            text: root.text
            font.pixelSize: Appearance.fontSizeSmall
            font.weight: Font.Medium
            color: root.contentColor
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
