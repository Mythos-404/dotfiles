import QtQuick
import Quickshell
import qs.ui

Text {
    id: root

    property bool filled: false
    property int weight: Font.Normal

    color: Appearance.textPrimary
    font.family: Appearance.iconFamily
    font.pixelSize: Appearance.iconSize
    font.weight: root.weight
    font.variableAxes: ({
            "FILL": root.filled ? 1.0 : 0.0,
            "wght": root.weight
        })
    font.hintingPreference: Font.PreferNoHinting
    renderType: Text.QtRendering
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    textFormat: Text.PlainText
}
