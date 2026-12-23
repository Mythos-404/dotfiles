import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services
import qs.ui
import qs.ui.components

BarGroup {
    id: root

    required property var screen
    property real maxTrackWidth: 165

    signal toggleRequested()

    readonly property bool isOpen: ShellState.activePopout === "media" && ShellState.activeScreenName === root.screen.name
    readonly property real progress: (Players.length > 0 && Players.position >= 0) ? Math.min(1, Players.position / Players.length) : (Players.playing ? 1.0 : 0.0)

    padding: 5
    spacing: 7
    subtle: true
    interactive: true
    active: isOpen

    onClicked: root.toggleRequested()
    onMiddleClicked: Players.togglePlaying()
    onWheel: deltaY => {
        if (deltaY < 0)
            Players.next();
        else if (deltaY > 0)
            Players.previous();
    }

    // Rounded Album Art Thumbnail
    ClippingRectangle {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: 22
        implicitHeight: 22
        radius: 11
        color: Appearance.primaryContainer

        Image {
            id: coverImg
            anchors.fill: parent
            source: Players.artUrl
            sourceSize.width: 64
            sourceSize.height: 64
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
        }

        MaterialIcon {
            anchors.centerIn: parent
            visible: coverImg.status !== Image.Ready
            text: "music_note"
            filled: true
            font.pixelSize: 13
            color: Appearance.textOnPrimaryContainer
        }
    }

    // Song Title & Artist
    StyledText {
        readonly property string fullLabel: Players.title + (Players.artist.length > 0 ? " · " + Players.artist : "")
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: Math.min(implicitWidth, root.maxTrackWidth)
        text: fullLabel
        font.pixelSize: Appearance.fontSizeSmall
        font.weight: Font.Medium
        color: Appearance.textPrimary
        elide: Text.ElideRight
    }

    // Circular Play/Pause Button with Progress Ring
    Item {
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: 24
        implicitHeight: 24

        CircularMeter {
            anchors.fill: parent
            size: 24
            strokeWidth: 2.0
            value: root.progress
            ringColor: Players.playing ? Appearance.primary : Appearance.outline
        }

        IconButton {
            anchors.centerIn: parent
            size: 20
            iconSize: 14
            filled: true
            icon: Players.playing ? "pause" : "play_arrow"
            color: Appearance.textPrimary
            onClicked: Players.togglePlaying()
        }
    }
}
