import QtQuick
import qs.ui

Rectangle {
    property bool hovered: false
    property bool pressed: false
    radius: Appearance.groupRadius
    color: pressed ? Appearance.pressedOverlay : hovered ? Appearance.hoverOverlay : "transparent"

    Behavior on color {
        ColorAnimation {
            duration: Appearance.animationDuration
        }
    }
}
