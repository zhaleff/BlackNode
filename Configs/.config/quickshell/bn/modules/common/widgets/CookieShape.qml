import QtQuick

Canvas {
    id: root
    property color color: "#000000"
    property int points: 6
    property bool alignToCorners: false
    antialiasing: true

    onColorChanged: requestPaint()
    onPointsChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        if (root.width <= 0 || root.height <= 0 || root.points < 3) return;

        // Smooth M3 cookie: a rounded polygon where each side eases into the
        // next one. Depth shrinks as the number of sides grows.
        const cx = root.width / 2;
        const cy = root.height / 2;
        const rim = Math.min(root.width, root.height) / 2;
        const count = Math.max(3, root.points);
        const depths = {
            3: 0.26, 4: 0.22, 5: 0.18, 6: 0.15, 7: 0.11, 8: 0.10,
            9: 0.09, 10: 0.08, 11: 0.075, 12: 0.07
        };
        const depth = depths[count] ?? 0.07;
        const steps = Math.max(240, count * 48);
        const start = root.alignToCorners
            ? -Math.PI / 2 + Math.PI / count
            : -Math.PI / 2;

        ctx.fillStyle = root.color;
        ctx.beginPath();
        for (let i = 0; i <= steps; i++) {
            const t = i / steps * Math.PI * 2;
            const bump = Math.pow(Math.abs(Math.cos(count * t / 2)), 1.5);
            const radius = (1 - depth + depth * bump) * rim;
            const angle = t + start;
            const x = cx + Math.cos(angle) * radius;
            const y = cy + Math.sin(angle) * radius;
            if (i === 0) ctx.moveTo(x, y);
            else ctx.lineTo(x, y);
        }
        ctx.closePath();
        ctx.fill();
    }
}
