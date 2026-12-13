import QtQuick
import qs.ui

Text {
    color: Appearance.textPrimary
    font.family: Appearance.fontFamily
    font.pixelSize: Appearance.fontSizeNormal
    font.hintingPreference: Font.PreferDefaultHinting
    renderType: Text.NativeRendering
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
    wrapMode: Text.NoWrap
}
