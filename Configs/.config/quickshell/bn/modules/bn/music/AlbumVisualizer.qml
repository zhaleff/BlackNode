import qs.modules.common
import qs.services
import QtQuick

/**
 * Album art clipped to a seven-point cookie that spins while playing and
 * morphs into a rounded square when paused.
 *
 * One Canvas owns shape, motion and art: clipping happens in 2D instead of
 * through OpacityMask/QSG layers, whose texture grabs are fragile on Qt 6.12.
 */
Item {
    id: root

    // Kept for MusicPanel compatibility (unused).
    property string cavaConfig: ""

    implicitWidth: 200
    implicitHeight: 200

    // 1 = playing (cookie), 0 = paused (rounded square).
    property real playMorph: Music.isPlaying ? 1 : 0
    Behavior on playMorph {
        SpringAnimation {
            spring: 400
            damping: 24
            mass: 1
        }
    }

    property real angle: 0
    NumberAnimation on angle {
        from: 0
        to: 360
        duration: 18000
        loops: Animation.Infinite
        running: root.visible && Music.isPlaying
        easing.type: Easing.Linear
    }

    Canvas {
        id: art
        anchors.fill: parent
        antialiasing: true

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onImageLoaded: requestPaint()
        Component.onCompleted: requestPaint()

        Connections {
            target: root
            function onPlayMorphChanged() { art.requestPaint(); }
            function onAngleChanged() { art.requestPaint(); }
        }
        Connections {
            target: Music
            function onArtUrlChanged() { art.requestPaint(); }
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (width <= 0 || height <= 0) return;

            const cx = width / 2;
            const cy = height / 2;
            const rim = Math.min(width, height) / 2;
            const m = root.playMorph;
            const spin = root.angle * Math.PI / 180;
            const steps = 336;

            ctx.save();
            ctx.beginPath();
            for (let i = 0; i <= steps; i++) {
                const t = i / steps * Math.PI * 2;
                const c = Math.cos(t);
                const s = Math.sin(t);
                // Rounded square: superellipse with corner radius ~28 at 200px.
                const square = rim / Math.pow(Math.pow(Math.abs(c), 7) + Math.pow(Math.abs(s), 7), 1 / 7);
                // Seven-point cookie, counter-rotated so the cover stays upright.
                const ct = t - spin + Math.PI / 7;
                const bump = Math.pow(Math.abs(Math.cos(7 * ct / 2)), 1.5);
                const cookie = (0.89 + 0.11 * bump) * rim;
                const radius = square * (1 - m) + cookie * m;
                const x = cx + c * radius;
                const y = cy + s * radius;
                if (i === 0) ctx.moveTo(x, y);
                else ctx.lineTo(x, y);
            }
            ctx.closePath();
            ctx.clip();

            ctx.fillStyle = Appearance.m3colors.m3surfaceContainerHighest;
            ctx.fillRect(0, 0, width, height);

            if (Music.artUrl.length > 0) {
                ctx.drawImage(Music.artUrl, 0, 0, width, height);
            } else {
                ctx.fillStyle = Appearance.m3colors.m3onSurfaceVariant;
                ctx.font = `${Math.round(width * 0.28)}px sans-serif`;
                ctx.textAlign = "center";
                ctx.textBaseline = "middle";
                ctx.fillText("♪", cx, cy);
            }
            ctx.restore();
        }
    }
}
