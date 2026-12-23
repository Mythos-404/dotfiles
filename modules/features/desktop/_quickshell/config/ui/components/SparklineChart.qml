import QtQuick
import qs.ui

Item {
    id: root

    property var values: []
    property color lineColor: Appearance.primary
    property real fillOpacityTop: 0.34
    property real fillOpacityBottom: 0.02

    implicitWidth: 140
    implicitHeight: 46

    onValuesChanged: chart.requestPaint()
    onLineColorChanged: chart.requestPaint()
    onWidthChanged: chart.requestPaint()
    onHeightChanged: chart.requestPaint()

    Canvas {
        id: chart
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();

            const list = root.values || [];
            if (width <= 2 || height <= 2)
                return;

            // Subtle baseline
            ctx.beginPath();
            ctx.moveTo(0, height - 1);
            ctx.lineTo(width, height - 1);
            ctx.lineWidth = 1;
            ctx.strokeStyle = Qt.alpha(Appearance.outlineVariant, 0.35);
            ctx.stroke();

            if (list.length < 2)
                return;

            const padTop = 3;
            const padBottom = 2;
            const usableH = height - padTop - padBottom;
            const stepX = width / (list.length - 1);

            const pts = [];
            for (let i = 0; i < list.length; i++) {
                const v = Math.max(0, Math.min(1, Number(list[i]) || 0));
                pts.push({
                    x: i * stepX,
                    y: padTop + usableH * (1 - v)
                });
            }

            // Smooth quadratic curve path
            ctx.beginPath();
            ctx.moveTo(pts[0].x, pts[0].y);
            for (let i = 0; i < pts.length - 1; i++) {
                const midX = (pts[i].x + pts[i + 1].x) / 2;
                const midY = (pts[i].y + pts[i + 1].y) / 2;
                ctx.quadraticCurveTo(pts[i].x, pts[i].y, midX, midY);
            }
            const last = pts[pts.length - 1];
            ctx.lineTo(last.x, last.y);

            // Stroke line
            ctx.lineWidth = 1.8;
            ctx.lineJoin = "round";
            ctx.lineCap = "round";
            ctx.strokeStyle = root.lineColor;
            ctx.stroke();

            // Fill gradient beneath curve
            ctx.lineTo(width, height);
            ctx.lineTo(0, height);
            ctx.closePath();

            const grad = ctx.createLinearGradient(0, 0, 0, height);
            grad.addColorStop(0, Qt.alpha(root.lineColor, root.fillOpacityTop));
            grad.addColorStop(1, Qt.alpha(root.lineColor, root.fillOpacityBottom));
            ctx.fillStyle = grad;
            ctx.fill();
        }
    }
}
