import QtQuick
import QtQuick.Layouts
import qs.ui

Item {
    id: root

    property string icon: ""
    property color color: Appearance.textPrimary
    property int iconSize: Appearance.iconSize
    property int size: Appearance.pillHeight - 2
    property bool active: false
    property bool filled: active
    property bool tonal: false
    property color activeBackground: Appearance.primaryContainer
    property color activeColor: Appearance.textOnPrimaryContainer

    readonly property alias hovered: mouse.containsMouse
    readonly property alias pressed: mouse.pressed

    signal clicked()
    signal rightClicked()
    signal middleClicked()

    implicitWidth: size
    implicitHeight: size
    Layout.minimumWidth: size
    Layout.preferredWidth: size
    Layout.maximumWidth: size
    Layout.minimumHeight: size
    Layout.preferredHeight: size
    Layout.maximumHeight: size
    Layout.alignment: Qt.AlignVCenter
    opacity: enabled ? 1.0 : 0.42
    scale: mouse.pressed ? 0.91 : 1.0

    Behavior on scale {
        NumberAnimation {
            duration: 100
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Appearance.fullRadius
        color: root.active ? root.activeBackground : (root.tonal ? Appearance.pillBackground : "transparent")

        Behavior on color {
            ColorAnimation {
                duration: Appearance.animFast
            }
        }
    }

    StateLayer {
        anchors.fill: parent
        radius: Appearance.fullRadius
        hovered: mouse.containsMouse
        pressed: mouse.pressed
    }

    MaterialIcon {
        anchors.fill: parent
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: root.icon
        filled: root.filled
        font.pixelSize: root.iconSize
        color: root.active ? root.activeColor : root.color

        Behavior on color {
            ColorAnimation {
                duration: Appearance.animFast
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: event => {
            if (!root.enabled)
                return;
            if (event.button === Qt.LeftButton)
                root.clicked();
            else if (event.button === Qt.RightButton)
                root.rightClicked();
            else if (event.button === Qt.MiddleButton)
                root.middleClicked();
        }
    }
}
