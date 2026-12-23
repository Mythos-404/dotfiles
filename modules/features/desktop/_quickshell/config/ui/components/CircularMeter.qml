import QtQuick
import qs.ui

Item {
    id: root

    property real value: 0
    property int size: 20
    property real strokeWidth: 2.3
    property string icon: ""
    property int iconSize: 11
    property color ringColor: {
        if (value > 0.88)
            return Appearance.error;
        if (value > 0.70)
            return Appearance.tertiary;
        return Appearance.primary;
    }
    property color trackColor: Qt.alpha(Appearance.textSecondary, 0.20)

    property real animatedValue: Math.max(0, Math.min(1, value))

    implicitWidth: size
    implicitHeight: size

    Behavior on animatedValue {
        NumberAnimation {
            duration: Appearance.animNormal
            easing.type: Easing.OutCubic
        }
    }

    onAnimatedValueChanged: canvas.requestPaint()
    onRingColorChanged: canvas.requestPaint()
    onTrackColorChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const cx = width / 2;
            const cy = height / 2;
            const r = Math.max(2, Math.min(cx, cy) - root.strokeWidth / 2 - 0.5);
            const startAngle = -Math.PI / 2;

            // Background track
            ctx.beginPath();
            ctx.arc(cx, cy, r, 0, Math.PI * 2);
            ctx.lineWidth = root.strokeWidth;
            ctx.strokeStyle = root.trackColor;
            ctx.stroke();

            // Active progress arc
            if (root.animatedValue > 0.005) {
                ctx.beginPath();
                ctx.arc(cx, cy, r, startAngle, startAngle + Math.PI * 2 * root.animatedValue);
                ctx.lineWidth = root.strokeWidth;
                ctx.lineCap = "round";
                ctx.strokeStyle = root.ringColor;
                ctx.stroke();
            }
        }
    }

    MaterialIcon {
        visible: root.icon.length > 0
        anchors.centerIn: parent
        text: root.icon
        font.pixelSize: root.iconSize
        color: root.value > 0.88 ? Appearance.error : Appearance.textSecondary
    }
}
