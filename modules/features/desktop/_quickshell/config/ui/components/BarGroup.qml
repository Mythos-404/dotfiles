import QtQuick
import QtQuick.Layouts
import qs.ui

Rectangle {
    id: root

    default property alias content: layout.data
    property real padding: Appearance.pillPaddingX
    property real spacing: Appearance.smallSpacing
    property bool interactive: false
    property bool active: false
    property bool subtle: false
    property color activeColor: Appearance.primaryContainer

    readonly property bool hovered: hoverHandler.hovered

    signal clicked()
    signal rightClicked()
    signal middleClicked()
    signal wheel(int deltaY)

    implicitWidth: layout.implicitWidth + padding * 2
    implicitHeight: Appearance.pillHeight
    radius: Appearance.pillRadius
    clip: true

    color: {
        if (active)
            return activeColor;
        if (interactive && bgMouse.pressed)
            return Appearance.surfaceContainerHighest;
        if (interactive && hovered)
            return Appearance.pillHover;
        return subtle ? "transparent" : Appearance.pillBackground;
    }

    border.width: active ? 1 : 0
    border.color: Qt.alpha(Appearance.primary, 0.38)

    Behavior on color {
        ColorAnimation {
            duration: Appearance.animFast
        }
    }

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Appearance.animNormal
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.standardCurve
        }
    }

    HoverHandler {
        id: hoverHandler
        enabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    // Placed behind layout (z: 0) so child buttons inside layout receive clicks first
    MouseArea {
        id: bgMouse
        z: 0
        enabled: root.interactive
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: event => {
            if (event.button === Qt.LeftButton)
                root.clicked();
            else if (event.button === Qt.RightButton)
                root.rightClicked();
            else if (event.button === Qt.MiddleButton)
                root.middleClicked();
        }
        onWheel: event => {
            if (event.angleDelta.y !== 0)
                root.wheel(event.angleDelta.y);
        }
    }

    RowLayout {
        id: layout
        z: 1
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.spacing
    }
}
