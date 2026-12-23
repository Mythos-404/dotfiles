import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.ui
import qs.ui.components

Item {
    id: root

    required property var screen

    readonly property var workspaces: Compositor.workspacesFor(root.screen)
    property bool wheelLocked: false

    implicitWidth: row.implicitWidth
    implicitHeight: Appearance.pillHeight

    Timer {
        id: wheelCooldown
        interval: 110
        onTriggered: root.wheelLocked = false
    }

    WheelHandler {
        onWheel: event => {
            if (root.wheelLocked || event.angleDelta.y === 0)
                return;
            root.wheelLocked = true;
            wheelCooldown.restart();
            Compositor.cycleWorkspace(event.angleDelta.y < 0 ? 1 : -1);
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5

        Repeater {
            model: root.workspaces

            Item {
                id: pill

                required property var modelData

                readonly property int wsId: modelData.id
                readonly property bool isActive: modelData.active
                readonly property bool isOccupied: modelData.occupied
                readonly property bool isUrgent: modelData.urgent
                readonly property var appClasses: modelData.appClasses ?? []
                readonly property var visibleApps: appClasses.slice(0, 3)
                readonly property int extraCount: Math.max(0, appClasses.length - 3)

                readonly property real targetWidth: {
                    if (isActive) {
                        return visibleApps.length > 0 ? innerContent.implicitWidth + 18 : 38;
                    }
                    if (isOccupied || isUrgent) {
                        return visibleApps.length > 0 ? innerContent.implicitWidth + 14 : 26;
                    }
                    return 16;
                }

                implicitWidth: targetWidth
                implicitHeight: 26
                width: implicitWidth
                height: 26

                Behavior on implicitWidth {
                    NumberAnimation {
                        duration: Appearance.animExpressive
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.expressiveCurve
                    }
                }

                // Morphing Pill / Geometric Dot Background
                Rectangle {
                    id: pillBg
                    anchors.centerIn: parent
                    width: (pill.isActive || pill.isOccupied || pill.isUrgent) ? parent.width : (mouse.containsMouse ? 10 : 7)
                    height: pill.isActive ? 26 : ((pill.isOccupied || pill.isUrgent) ? 24 : (mouse.containsMouse ? 10 : 7))
                    radius: Appearance.fullRadius

                    color: {
                        if (pill.isActive)
                            return Appearance.activeWorkspace;
                        if (pill.isUrgent)
                            return Appearance.error;
                        if (pill.isOccupied)
                            return mouse.containsMouse ? Appearance.pillHover : Appearance.occupiedWorkspace;
                        return mouse.containsMouse ? Appearance.primary : Appearance.emptyWorkspace;
                    }

                    Behavior on width {
                        NumberAnimation {
                            duration: Appearance.animExpressive
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.expressiveCurve
                        }
                    }

                    Behavior on height {
                        NumberAnimation {
                            duration: Appearance.animNormal
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.expressiveCurve
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Appearance.animFast
                        }
                    }
                }

                // Active / Occupied Content (Workspace Number + Real App Icons)
                Row {
                    id: innerContent
                    anchors.centerIn: parent
                    spacing: 4
                    visible: pill.isActive || pill.isOccupied || pill.isUrgent
                    opacity: visible ? 1.0 : 0.0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Appearance.animFast
                        }
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: pill.modelData.name
                        font.family: Appearance.numberFontFamily
                        font.pixelSize: pill.isActive ? Appearance.fontSizeSmall : Appearance.fontSizeTiny
                        font.weight: pill.isActive ? Font.Bold : Font.DemiBold
                        color: {
                            if (pill.isActive)
                                return Appearance.activeWorkspaceText;
                            if (pill.isUrgent)
                                return Appearance.textOnError;
                            return Appearance.occupiedWorkspaceText;
                        }
                    }

                    Repeater {
                        model: pill.visibleApps

                        Item {
                            id: appBadge
                            required property string modelData
                            readonly property string iconSrc: AppIcons.iconSource(modelData)

                            anchors.verticalCenter: parent.verticalCenter
                            width: pill.isActive ? 15 : 14
                            height: pill.isActive ? 15 : 14

                            Image {
                                id: appImg
                                anchors.fill: parent
                                source: appBadge.iconSrc
                                sourceSize.width: 32
                                sourceSize.height: 32
                                smooth: true
                                mipmap: true
                                cache: true
                                asynchronous: false
                                visible: appBadge.iconSrc.length > 0 && status === Image.Ready
                                opacity: pill.isActive ? 1.0 : 0.85
                            }

                            MaterialIcon {
                                anchors.centerIn: parent
                                visible: appImg.status !== Image.Ready
                                text: AppIcons.fallbackSymbol(appBadge.modelData)
                                font.pixelSize: pill.isActive ? 13 : 12
                                color: pill.isActive ? Appearance.activeWorkspaceText : Appearance.occupiedWorkspaceText
                            }
                        }
                    }

                    StyledText {
                        visible: pill.extraCount > 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: "+" + pill.extraCount
                        font.family: Appearance.numberFontFamily
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: pill.isActive ? Appearance.activeWorkspaceText : Appearance.occupiedWorkspaceText
                    }
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Compositor.focusWorkspace(pill.wsId)
                }
            }
        }
    }
}
