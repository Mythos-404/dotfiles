import QtQuick
import qs.ui

Text {
    color: Appearance.textPrimary
    font.family: Appearance.fontFamily
    font.pixelSize: Appearance.fontSizeNormal
    font.hintingPreference: Font.PreferNoHinting
    renderType: Text.QtRendering
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
    wrapMode: Text.NoWrap
}
