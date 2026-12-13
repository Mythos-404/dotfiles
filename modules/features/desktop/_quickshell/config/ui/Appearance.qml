pragma Singleton

import QtQuick
import Quickshell
import qs.services

Singleton {
    id: root

    readonly property bool dark: !Theme.light
    readonly property color surface: Theme.colors.surface
    readonly property color surfaceContainer: Theme.colors.surface_container
    readonly property color surfaceContainerHigh: Theme.colors.surface_container_high
    readonly property color surfaceContainerHighest: Theme.colors.surface_container_highest
    readonly property color textPrimary: dark ? "#ffffff" : "#101014"
    readonly property color textSecondary: dark ? "#e6e6ee" : "#3a3a45"
    readonly property color outline: dark ? "#9a9aa6" : "#6a6a75"
    readonly property color outlineVariant: dark ? "#3a3a46" : "#d0d0d8"
    readonly property color primary: Theme.colors.primary
    readonly property color textOnPrimary: Theme.colors.on_primary
    readonly property color primaryContainer: Theme.colors.primary_container
    readonly property color textOnPrimaryContainer: Theme.colors.on_primary_container
    readonly property color secondaryContainer: Theme.colors.secondary_container
    readonly property color textOnSecondaryContainer: Theme.colors.on_secondary_container
    readonly property color error: Theme.colors.error
    readonly property color textOnError: Theme.colors.on_error

    readonly property color barBackground: dark ? "#181820" : "#f7f7fa"
    readonly property color barBorder: dark ? "#3a3a46" : "#c9c9d3"
    readonly property color groupBackground: dark ? "#23232c" : "#ffffff"
    readonly property color groupBorder: dark ? "#3a3a46" : "#d0d0d8"
    readonly property color popupBackground: dark ? "#23232c" : "#ffffff"
    readonly property color popupBorder: dark ? "#3a3a46" : "#d0d0d8"
    readonly property color hoverOverlay: Qt.alpha(textPrimary, 0.08)
    readonly property color pressedOverlay: Qt.alpha(textPrimary, 0.14)
    readonly property color activeWorkspace: primary
    readonly property color activeWorkspaceText: textOnPrimary
    readonly property color occupiedWorkspace: Qt.alpha(primary, 0.16)

    readonly property int barHeight: 40
    readonly property int groupHeight: 32
    readonly property int groupPadding: 5
    readonly property int groupRadius: 10
    readonly property int popupRadius: 18
    readonly property int fullRadius: 9999
    readonly property int pagePadding: 12
    readonly property int spacing: 6
    readonly property int smallSpacing: 4
    readonly property int tinySpacing: 2
    readonly property int fontSizeTiny: 11
    readonly property int fontSizeSmall: 12
    readonly property int fontSizeNormal: 14
    readonly property int fontSizeLarge: 16
    readonly property int iconSize: 19
    readonly property int smallIconSize: 17
    readonly property int animationDuration: 160
    readonly property int slowAnimationDuration: 220
    readonly property string fontFamily: "Source Sans 3"
    readonly property string numberFontFamily: "Maple Mono NF CN"
    readonly property string iconFamily: "Material Symbols Rounded"
}
