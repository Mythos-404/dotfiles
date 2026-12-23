import QtQuick
import qs.ui

Item {
    id: root

    property real value: 0
    property real stepSize: 0.05
    property bool muted: false
    property color accentColor: muted ? Appearance.error : Appearance.primary
    property color trackColor: Qt.alpha(Appearance.textSecondary, 0.18)
    readonly property bool dragging: dragArea.pressed

    signal moved(real newValue)

    implicitWidth: 200
    implicitHeight: 26

    function clamp(v: real): real {
        return Math.max(0, Math.min(1, v));
    }

    function updateFromX(posX: real): void {
        if (width <= 0)
            return;
        root.moved(clamp(posX / width));
    }

    Rectangle {
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: dragArea.containsMouse || dragArea.pressed ? 12 : 10
        radius: height / 2
        color: root.trackColor
        clip: true

        Behavior on height {
            NumberAnimation {
                duration: Appearance.animFast
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            width: Math.max(parent.height, root.clamp(root.value) * parent.width)
            visible: root.value > 0.002
            height: parent.height
            radius: height / 2
            color: root.accentColor

            Behavior on width {
                enabled: !root.dragging
                NumberAnimation {
                    duration: 90
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: Appearance.animFast
                }
            }
        }
    }

    // Pill handle indicator
    Rectangle {
        readonly property real clampedX: root.clamp(root.value) * (root.width - width)
        x: clampedX
        anchors.verticalCenter: parent.verticalCenter
        width: dragArea.pressed ? 6 : 4
        height: dragArea.containsMouse || dragArea.pressed ? 18 : 14
        radius: width / 2
        color: Appearance.textPrimary
        opacity: dragArea.containsMouse || dragArea.pressed ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation {
                duration: Appearance.animFast
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: Appearance.animFast
            }
        }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

        onPressed: event => {
            if (root.enabled)
                root.updateFromX(event.x);
        }
        onPositionChanged: event => {
            if (pressed && root.enabled)
                root.updateFromX(event.x);
        }
        onWheel: event => {
            if (!root.enabled || event.angleDelta.y === 0)
                return;
            const delta = event.angleDelta.y > 0 ? root.stepSize : -root.stepSize;
            root.moved(root.clamp(root.value + delta));
        }
    }
}
