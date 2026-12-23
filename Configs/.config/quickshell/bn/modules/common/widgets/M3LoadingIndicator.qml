import qs.modules.common
import QtQuick

// M3E loading indicator: morphs and rotates through the seven expressive
// shapes (soft burst, 9-sided cookie, pentagon, pill, sunny, 4-sided cookie,
// oval). Uncontained floats freely; contained places it in a solid circle.
Canvas {
    id: root

    property bool contained: false
    property int size: 48
    property bool running: true
    property real cycleDuration: 4550 // 7 shapes x ~650ms
    property real turnsPerCycle: 2
    property real morphFraction: 0.5
    property color color: Appearance.m3colors.m3primary
    property color containerColor: Appearance.m3colors.m3primary
    property color shapeColor: Appearance.m3colors.m3onPrimary
    property string label: "Loading"

    readonly property int shapeCount: 7

    property real cycleProgress: 0

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size
    antialiasing: true

    Accessible.role: Accessible.ProgressBar
    Accessible.name: root.label

    NumberAnimation on cycleProgress {
        running: root.running && root.visible
        loops: Animation.Infinite
        from: 0
        to: 1
        duration: root.cycleDuration
        easing.type: Easing.Linear
    }

    onCycleProgressChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onContainedChanged: requestPaint()
    onColorChanged: requestPaint()
    onContainerColorChanged: requestPaint()
    onShapeColorChanged: requestPaint()
    onRunningChanged: requestPaint()
    Component.onCompleted: requestPaint()

    function ellipseRadius(angle, a, b, rotation) {
        const local = angle - rotation;
        const c = Math.cos(local);
        const s = Math.sin(local);
        return 1 / Math.sqrt((c * c) / (a * a) + (s * s) / (b * b));
    }

    function superellipseRadius(angle, a, b, exponent, rotation) {
        const local = angle - rotation;
        const c = Math.abs(Math.cos(local)) / a;
        const s = Math.abs(Math.sin(local)) / b;
        return 1 / Math.pow(Math.pow(c, exponent) + Math.pow(s, exponent), 1 / exponent);
    }

    function cookieRadius(angle, lobes, depth, power, phase) {
        const bump = Math.pow(Math.abs(Math.cos(lobes * (angle - phase) / 2)), power);
        return 1 - depth + depth * bump;
    }

    function polygonRadius(angle, sides, roundness, rotation) {
        const sector = Math.PI * 2 / sides;
        const local = angle - rotation;
        const a = ((local % sector) + sector) % sector;
        const polygon = Math.cos(Math.PI / sides) / Math.cos(a - Math.PI / sides);
        return polygon * (1 - roundness) + roundness;
    }

    function shapeRadius(index, angle) {
        switch (index) {
        case 0: // Soft burst
            return root.cookieRadius(angle, 8, 0.32, 1.35, 0);
        case 1: // 9-sided cookie
            return root.cookieRadius(angle, 9, 0.12, 1.5, 0);
        case 2: // Rounded pentagon
            return root.polygonRadius(angle, 5, 0.55, -Math.PI / 2);
        case 3: // Tilted pill
            return root.superellipseRadius(angle, 1, 0.54, 3.6, Math.PI / 4);
        case 4: // Sunny
            return root.cookieRadius(angle, 12, 0.17, 1.35, 0);
        case 5: // 4-sided cookie
            return root.cookieRadius(angle, 4, 0.24, 1.5, 0);
        default: // Horizontal oval
            return root.ellipseRadius(angle, 1, 0.68, 0);
        }
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        if (root.width <= 0 || root.height <= 0) return;

        const cx = root.width / 2;
        const cy = root.height / 2;
        const outer = Math.min(root.width, root.height) / 2;

        if (root.contained) {
            ctx.fillStyle = root.containerColor;
            ctx.beginPath();
            ctx.arc(cx, cy, outer, 0, Math.PI * 2);
            ctx.fill();
        }

        const radius = outer * (root.contained ? 0.54 : 0.88);
        const cycle = root.cycleProgress - Math.floor(root.cycleProgress);
        const scaled = cycle * root.shapeCount;
        const index = Math.floor(scaled) % root.shapeCount;
        const next = (index + 1) % root.shapeCount;
        const frac = scaled - Math.floor(scaled);

        let mix = Math.min(1, frac / root.morphFraction);
        mix = mix * mix * (3 - 2 * mix);

        const rotation = cycle * Math.PI * 2 * root.turnsPerCycle;
        const steps = 180;

        ctx.beginPath();
        for (let i = 0; i <= steps; i++) {
            const theta = i / steps * Math.PI * 2;
            const local = theta - rotation;
            const from = root.shapeRadius(index, local);
            const to = root.shapeRadius(next, local);
            const r = (from + (to - from) * mix) * radius;
            const x = cx + Math.cos(theta) * r;
            const y = cy + Math.sin(theta) * r;
            if (i === 0) ctx.moveTo(x, y);
            else ctx.lineTo(x, y);
        }
        ctx.closePath();
        ctx.fillStyle = root.contained ? root.shapeColor : root.color;
        ctx.fill();
    }
}
