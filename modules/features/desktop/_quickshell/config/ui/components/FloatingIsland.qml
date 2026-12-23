import QtQuick
import QtQuick.Layouts
import qs.ui

Rectangle {
    id: root

    default property alias content: layout.data
    property bool shown: true
    property real paddingX: Appearance.islandPaddingX
    property real spacing: Appearance.smallSpacing
    property real maxWidth: -1
    property int contentAlignment: Qt.AlignLeft

    readonly property real desiredWidth: {
        if (!shown)
            return 0;
        const raw = layout.implicitWidth + paddingX * 2;
        return maxWidth > 0 ? Math.min(maxWidth, raw) : raw;
    }

    implicitWidth: desiredWidth
    implicitHeight: Appearance.islandHeight
    visible: opacity > 0.01 && width > 2
    opacity: shown ? 1.0 : 0.0
    radius: Appearance.islandRadius
    color: Appearance.islandBackground
    border.width: 1
    border.color: Appearance.islandBorder
    clip: true

    Behavior on implicitWidth {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Appearance.animFast
            easing.type: Easing.OutCubic
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: Appearance.animNormal
        }
    }

    Behavior on border.color {
        ColorAnimation {
            duration: Appearance.animNormal
        }
    }

    // Top inner glass highlight rim
    Rectangle {
        anchors.top: parent.top
        anchors.topMargin: 1
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: parent.radius * 0.7
        anchors.rightMargin: parent.radius * 0.7
        height: 1
        color: Appearance.islandHighlight
    }

    RowLayout {
        id: layout

        x: {
            if (root.contentAlignment === Qt.AlignRight)
                return root.width - width - root.paddingX;
            if (root.contentAlignment === Qt.AlignHCenter)
                return Math.round((root.width - width) / 2);
            return root.paddingX;
        }
        anchors.verticalCenter: parent.verticalCenter
        height: Appearance.pillHeight
        spacing: root.spacing
    }
}
