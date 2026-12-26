import qs.modules.common
import QtQuick

// Circular progress with a rounded head, drawn from 12 o'clock clockwise.
Canvas {
    id: root

    property real progress: 0
    property color color: Appearance.m3colors.m3primary
    property color trackColor: Appearance.m3colors.m3surfaceContainerHighest
    property real thickness: 5

    property real displayed: progress

    Behavior on displayed {
        NumberAnimation {
            duration: 320
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
    }
    Behavior on color {
        ColorAnimation {
            duration: 300
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.snappy
        }
    }

    onDisplayedChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onColorChanged: requestPaint()
    onTrackColorChanged: requestPaint()
    onThicknessChanged: requestPaint()

    Connections {
        target: Appearance.m3colors
        function onM3primaryChanged() { root.requestPaint(); }
        function onM3surfaceContainerHighestChanged() { root.requestPaint(); }
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const radius = Math.min(width, height) / 2 - root.thickness;
        const cx = width / 2;
        const cy = height / 2;
        const start = -Math.PI / 2;
        const value = Math.max(0, Math.min(1, root.displayed));

        ctx.lineWidth = root.thickness;
        ctx.lineCap = "round";

        ctx.strokeStyle = root.trackColor;
        ctx.beginPath();
        ctx.arc(cx, cy, radius, 0, Math.PI * 2);
        ctx.stroke();

        if (value <= 0) return;
        ctx.strokeStyle = root.color;
        ctx.beginPath();
        ctx.arc(cx, cy, radius, start, start + Math.PI * 2 * value);
        ctx.stroke();
    }
}
