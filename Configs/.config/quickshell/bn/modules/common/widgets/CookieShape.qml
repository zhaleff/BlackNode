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
        ctx.fillStyle = root.color;
        const size = Math.min(root.width, root.height);
        const cx = root.width / 2;
        const cy = root.height / 2;
        const base = size * 0.4275;
        const amp = size * 0.0575;
        const steps = Math.max(120, root.points * 24);
        const start = root.alignToCorners ? -Math.PI / root.points : -Math.PI / 2;
        ctx.beginPath();
        for (let i = 0; i <= steps; i++) {
            const t = i / steps * Math.PI * 2;
            const angle = start + t;
            const radius = base + amp * Math.cos(root.points * t);
            const x = cx + Math.cos(angle) * radius;
            const y = cy + Math.sin(angle) * radius;
            if (i === 0) ctx.moveTo(x, y);
            else ctx.lineTo(x, y);
        }
        ctx.closePath();
        ctx.fill();
    }
}
