pragma Singleton

import QtQuick
import Quickshell
import qs.services

Singleton {
    id: root

    readonly property bool dark: !Theme.light

    // Core Material 3 dynamic palette roles (driven by Matugen wallpaper engine)
    readonly property color surface: Theme.colors.surface
    readonly property color surfaceDim: Theme.colors.surface_dim
    readonly property color surfaceBright: Theme.colors.surface_bright
    readonly property color surfaceContainerLowest: Theme.colors.surface_container_lowest
    readonly property color surfaceContainerLow: Theme.colors.surface_container_low
    readonly property color surfaceContainer: Theme.colors.surface_container
    readonly property color surfaceContainerHigh: Theme.colors.surface_container_high
    readonly property color surfaceContainerHighest: Theme.colors.surface_container_highest

    readonly property color textPrimary: Theme.colors.on_surface
    readonly property color textSecondary: Theme.colors.on_surface_variant
    readonly property color textMuted: Theme.colors.outline
    readonly property color outline: Theme.colors.outline
    readonly property color outlineVariant: Theme.colors.outline_variant

    readonly property color primary: Theme.colors.primary
    readonly property color textOnPrimary: Theme.colors.on_primary
    readonly property color primaryContainer: Theme.colors.primary_container
    readonly property color textOnPrimaryContainer: Theme.colors.on_primary_container

    readonly property color secondary: Theme.colors.secondary
    readonly property color textOnSecondary: Theme.colors.on_secondary
    readonly property color secondaryContainer: Theme.colors.secondary_container
    readonly property color textOnSecondaryContainer: Theme.colors.on_secondary_container

    readonly property color tertiary: Theme.colors.tertiary
    readonly property color textOnTertiary: Theme.colors.on_tertiary
    readonly property color tertiaryContainer: Theme.colors.tertiary_container
    readonly property color textOnTertiaryContainer: Theme.colors.on_tertiary_container

    readonly property color error: Theme.colors.error
    readonly property color textOnError: Theme.colors.on_error
    readonly property color errorContainer: Theme.colors.error_container
    readonly property color textOnErrorContainer: Theme.colors.on_error_container

    // Frosted-glass translucent surfaces tuned for Hyprland blur (ignore_alpha = 0.50)
    readonly property color islandBackground: Qt.alpha(surfaceContainerLow, dark ? 0.74 : 0.84)
    readonly property color islandBorder: Qt.alpha(outlineVariant, dark ? 0.44 : 0.56)
    readonly property color islandHighlight: Qt.alpha(textPrimary, dark ? 0.06 : 0.35)

    readonly property color pillBackground: Qt.alpha(surfaceContainerHigh, dark ? 0.66 : 0.76)
    readonly property color pillHover: Qt.alpha(surfaceContainerHighest, dark ? 0.86 : 0.92)
    readonly property color pillActive: primaryContainer
    readonly property color pillActiveText: textOnPrimaryContainer

    readonly property color popupBackground: Qt.alpha(surfaceContainerLow, dark ? 0.82 : 0.90)
    readonly property color popupCard: Qt.alpha(surfaceContainerHigh, dark ? 0.72 : 0.82)
    readonly property color popupCardHover: Qt.alpha(surfaceContainerHighest, dark ? 0.88 : 0.94)
    readonly property color popupBorder: Qt.alpha(outlineVariant, dark ? 0.48 : 0.62)

    readonly property color hoverOverlay: Qt.alpha(textPrimary, dark ? 0.08 : 0.06)
    readonly property color pressedOverlay: Qt.alpha(textPrimary, dark ? 0.14 : 0.11)

    // Workspace semantic roles
    readonly property color activeWorkspace: primary
    readonly property color activeWorkspaceText: textOnPrimary
    readonly property color occupiedWorkspace: Qt.alpha(secondaryContainer, dark ? 0.78 : 0.86)
    readonly property color occupiedWorkspaceText: textOnSecondaryContainer
    readonly property color emptyWorkspace: Qt.alpha(onSurfaceDotColor, dark ? 0.34 : 0.38)
    readonly property color onSurfaceDotColor: outline

    // Backward-compatibility aliases
    readonly property color barBackground: islandBackground
    readonly property color barBorder: islandBorder
    readonly property color groupBackground: pillBackground
    readonly property color groupBorder: Qt.alpha(outlineVariant, 0.25)

    // Geometry & Layout tokens (calibrated for 4K@1.25x & rounding = 18)
    readonly property int barMarginTop: 6
    readonly property int barMarginX: 10
    readonly property int islandHeight: 38
    readonly property int islandPaddingX: 6
    readonly property int islandSpacing: 8
    readonly property int islandRadius: 19
    readonly property int barExclusiveZone: barMarginTop + islandHeight + 2
    readonly property int barHeight: barExclusiveZone

    readonly property int pillHeight: 28
    readonly property int pillPaddingX: 10
    readonly property int pillRadius: 14
    readonly property int groupHeight: pillHeight
    readonly property int groupPadding: 5
    readonly property int groupRadius: pillRadius

    readonly property int popupRadius: 22
    readonly property int cardRadius: 16
    readonly property int fullRadius: 9999
    readonly property int pagePadding: barMarginX

    readonly property int spacing: 8
    readonly property int smallSpacing: 6
    readonly property int tinySpacing: 4

    // Typography
    readonly property int fontSizeTiny: 11
    readonly property int fontSizeSmall: 12
    readonly property int fontSizeNormal: 13
    readonly property int fontSizeMedium: 15
    readonly property int fontSizeLarge: 16
    readonly property int fontSizeHero: 24

    readonly property int iconSize: 18
    readonly property int smallIconSize: 16
    readonly property int largeIconSize: 22

    readonly property string fontFamily: "Source Sans 3"
    readonly property string numberFontFamily: "Maple Mono NF CN"
    readonly property string iconFamily: "Material Symbols Rounded"

    // 150Hz Expressive Motion tokens
    readonly property int animFast: 140
    readonly property int animNormal: 220
    readonly property int animExpressive: 310
    readonly property int animationDuration: animFast
    readonly property int slowAnimationDuration: animNormal

    readonly property list<real> expressiveCurve: [0.38, 1.21, 0.22, 1.0, 1.0, 1.0]
    readonly property list<real> standardCurve: [0.05, 0.70, 0.10, 1.0, 1.0, 1.0]
}
