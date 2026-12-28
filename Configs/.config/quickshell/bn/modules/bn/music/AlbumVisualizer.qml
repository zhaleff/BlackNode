import qs.modules.common
import qs.modules.common.widgets
import qs.services
import Qt5Compat.GraphicalEffects
import QtQuick

/**
 * Album art clipped to a 7-point M3E cookie that spins while playing and
 * morphs into a rounded square when paused.
 * The mask is a single Canvas node to keep the OpacityMask layer simple.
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

    Rectangle {
        id: art
        anchors.fill: parent
        color: Appearance.m3colors.m3surfaceContainerHighest
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Canvas {
                id: mask
                width: art.width
                height: art.height
                antialiasing: true

                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                Connections {
                    target: root
                    function onPlayMorphChanged() { mask.requestPaint(); }
                    function onAngleChanged() { mask.requestPaint(); }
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

                    ctx.fillStyle = "white";
                    ctx.beginPath();
                    for (let i = 0; i <= steps; i++) {
                        const t = i / steps * Math.PI * 2;
                        const c = Math.cos(t);
                        const s = Math.sin(t);
                        // Rounded square (superellipse approximation of radius 28).
                        const sq = rim / Math.pow(Math.pow(Math.abs(c), 7) + Math.pow(Math.abs(s), 7), 1 / 7);
                        // Seven-point cookie, rotated by spin.
                        const ct = t - spin + Math.PI / 7;
                        const bump = Math.pow(Math.abs(Math.cos(7 * ct / 2)), 1.5);
                        const cookie = (0.89 + 0.11 * bump) * rim;
                        const r = sq * (1 - m) + cookie * m;
                        const x = cx + c * r;
                        const y = cy + s * r;
                        if (i === 0) ctx.moveTo(x, y);
                        else ctx.lineTo(x, y);
                    }
                    ctx.closePath();
                    ctx.fill();
                }
            }
        }

        Image {
            id: cover
            anchors.fill: parent
            source: Music.artUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 512
            sourceSize.height: 512
        }

        MaterialSymbol {
            anchors.centerIn: parent
            visible: cover.status !== Image.Ready
            text: "music_note"
            iconSize: Math.round(root.width * 0.28)
            color: Appearance.m3colors.m3onSurfaceVariant
        }
    }
}
