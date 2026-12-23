import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.ui
import qs.ui.popouts

Scope {
    id: root

    property string currentKind: ""
    property bool presenting: false
    property bool morphHeight: false

    readonly property bool isOpen: ShellState.activePopout !== ""
    readonly property bool surfaceActive: presenting || closeTimer.running

    readonly property var targetScreen: {
        if (ShellState.activeScreenName.length > 0) {
            const found = Quickshell.screens.find(s => s.name === ShellState.activeScreenName);
            if (found)
                return found;
        }
        return Quickshell.screens.find(s => s.name === Compositor.focusedScreenName) ?? Quickshell.screens[0] ?? null;
    }

    readonly property real screenWidth: targetScreen ? targetScreen.width : (window.width > 0 ? window.width : 1920)

    Connections {
        target: ShellState

        function onActivePopoutChanged() {
            const next = ShellState.activePopout;
            if (next !== "") {
                closeTimer.stop();
                morphTimer.stop();
                root.morphHeight = false;

                const wasPresenting = root.presenting;
                if (wasPresenting) {
                    // Brief micro-pop in place at the new button anchor without any horizontal slide
                    root.presenting = false;
                }
                root.currentKind = next;

                Qt.callLater(() => {
                    if (ShellState.activePopout !== "") {
                        root.presenting = true;
                        morphTimer.restart();
                    }
                });
            } else {
                morphTimer.stop();
                root.morphHeight = false;
                root.presenting = false;
                closeTimer.restart();
            }
        }
    }

    Timer {
        id: morphTimer
        interval: 40
        onTriggered: {
            if (root.presenting)
                root.morphHeight = true;
        }
    }

    Timer {
        id: closeTimer
        interval: Appearance.animFast + 30
        onTriggered: {
            if (ShellState.activePopout === "")
                root.currentKind = "";
        }
    }

    // Keep layer-shell surface pre-mapped and pre-configured so opening has zero 1st-frame (0,0) flash
    PanelWindow {
        id: window

        screen: root.targetScreen
        visible: root.targetScreen !== null
        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }
        color: "transparent"
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.namespace: "quickshell:popout"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.isOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        mask: Region {
            item: root.isOpen ? fullMask : emptyMask
        }

        BackgroundEffect.blurRegion: Region {
            item: root.surfaceActive ? cardContainer : emptyMask
            radius: Appearance.popupRadius
        }

        Item {
            id: emptyMask
            width: 0
            height: 0
        }

        Item {
            id: fullMask
            anchors.fill: parent
        }

        // Click-outside dismissal backdrop
        MouseArea {
            anchors.fill: parent
            enabled: root.isOpen
            onClicked: ShellState.closePopout()
        }

        FocusScope {
            anchors.fill: parent
            focus: root.isOpen

            Keys.onEscapePressed: ShellState.closePopout()

            Rectangle {
                id: cardContainer

                readonly property real marginX: Appearance.barMarginX
                readonly property real cardWidth: activeLoader.item ? activeLoader.item.implicitWidth : 360
                readonly property real cardHeight: activeLoader.item ? activeLoader.item.implicitHeight : 120
                readonly property real desiredX: {
                    if (root.currentKind === "media")
                        return ShellState.mediaAnchorX - cardWidth / 2;
                    if (root.currentKind === "calendar")
                        return ShellState.calendarAnchorX - cardWidth / 2;
                    if (root.currentKind === "trayMenu")
                        return ShellState.trayMenuAnchorX - cardWidth / 2;
                    return root.screenWidth - cardWidth - marginX;
                }

                visible: root.surfaceActive && root.currentKind !== "" && activeLoader.item !== null
                x: Math.max(marginX, Math.min(root.screenWidth - cardWidth - marginX, desiredX))
                y: root.presenting ? 6 : -6
                width: cardWidth
                height: cardHeight
                radius: Appearance.popupRadius
                color: Appearance.popupBackground
                border.width: 1
                border.color: Appearance.popupBorder
                opacity: root.presenting ? 1.0 : 0.0
                scale: root.presenting ? 1.0 : 0.96
                transformOrigin: Item.Top
                clip: true

                Behavior on y {
                    NumberAnimation {
                        duration: Appearance.animNormal
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.expressiveCurve
                    }
                }

                Behavior on height {
                    enabled: root.morphHeight
                    NumberAnimation {
                        duration: Appearance.animNormal
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.standardCurve
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Appearance.animFast
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Appearance.animNormal
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.expressiveCurve
                    }
                }

                // Prevent clicks inside the card from reaching the dismissal backdrop
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                }

                // Subtle top inner glass specular highlight
                Rectangle {
                    z: 2
                    anchors.top: parent.top
                    anchors.topMargin: 1
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: parent.radius * 0.7
                    anchors.rightMargin: parent.radius * 0.7
                    height: 1
                    color: Appearance.islandHighlight
                }

                Item {
                    id: contentStack
                    z: 1
                    width: parent.width
                    height: parent.height

                    Loader {
                        id: activeLoader
                        sourceComponent: {
                            switch (root.currentKind) {
                            case "media":
                                return mediaComp;
                            case "calendar":
                                return calendarComp;
                            case "control":
                                return controlComp;
                            case "notifications":
                                return notifComp;
                            case "trayMenu":
                                return trayMenuComp;
                            default:
                                return null;
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: mediaComp
        MediaPopout {}
    }

    Component {
        id: calendarComp
        CalendarResourcesPopout {}
    }

    Component {
        id: controlComp
        ControlCenterPopout {}
    }

    Component {
        id: notifComp
        NotificationCenterPopout {}
    }

    Component {
        id: trayMenuComp
        TrayMenuPopout {}
    }
}
