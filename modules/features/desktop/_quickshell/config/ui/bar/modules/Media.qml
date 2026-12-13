import QtQuick
import QtQuick.Layouts
import qs.services
import qs.ui
import qs.ui.components

RowLayout {
    id: root

    visible: Players.available && Players.title.length > 0
    spacing: Appearance.smallSpacing

    IconButton {
        icon: Players.playing ? "pause" : "play_arrow"
        iconSize: Appearance.smallIconSize + 1
        onClicked: Players.togglePlaying()
    }

    StyledText {
        Layout.fillWidth: true
        text: Players.title + (Players.artist.length > 0 ? " • " + Players.artist : "")
        font.pixelSize: Appearance.fontSizeSmall
        color: Appearance.textPrimary
        elide: Text.ElideRight
    }
}
