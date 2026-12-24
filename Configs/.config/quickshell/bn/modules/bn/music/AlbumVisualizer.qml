import qs.modules.common
import qs.modules.common.widgets
import qs.services
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell
import Quickshell.Io

// Circular cover with a simple radial cava ring. Bars are straight lines
// with round caps pointing outward; the cover is masked to a clean circle.
Item {
    id: art

    property string cavaConfig: ""

    implicitWidth: 200
    implicitHeight: 200

    Rectangle {
        anchors.centerIn: parent
        width: parent.width - 28
        height: width
        radius: width / 2
        color: Appearance.m3colors.m3surfaceContainerHighest
        clip: true

        Image {
            id: cover
            anchors.fill: parent
            source: Music.artUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
            layer.enabled: visible
            layer.effect: OpacityMask {
                maskSource: Rectangle {
                    width: cover.width
                    height: cover.height
                    radius: width / 2
                    color: "black"
                }
            }
        }

        MaterialSymbol {
            anchors.centerIn: parent
            visible: !cover.visible
            text: "music_note"
            iconSize: Math.round(art.width * 0.3)
            color: Appearance.m3colors.m3onSurfaceVariant
        }
    }

    Canvas {
        id: cavaRing
        anchors.fill: parent
        property var bars: []
        property real amplitude: Music.isPlaying ? 1 : 0

        Behavior on amplitude {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutCubic
            }
        }

        onAmplitudeChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const values = bars;
            if (values.length === 0) return;
            const count = values.length;
            const cx = width / 2;
            const cy = height / 2;
            const inner = Math.min(width, height) / 2 - 8;
            const maxLength = 14 * amplitude;

            let peak = 1;
            for (const item of values) peak = Math.max(peak, Number(item) || 0);
            const norm = Math.max(peak, 12);

            ctx.strokeStyle = Appearance.m3colors.m3primary;
            ctx.lineWidth = 3.5;
            ctx.lineCap = "round";

            for (let i = 0; i < count; i++) {
                const angle = (i / count) * Math.PI * 2 - Math.PI / 2;
                const value = Math.min(1, (Number(values[i]) || 0) / norm);
                const outer = inner + 2 + value * maxLength;
                ctx.beginPath();
                ctx.moveTo(cx + Math.cos(angle) * inner, cy + Math.sin(angle) * inner);
                ctx.lineTo(cx + Math.cos(angle) * outer, cy + Math.sin(angle) * outer);
                ctx.stroke();
            }
        }

        Connections {
            target: Appearance.m3colors
            function onM3primaryChanged() { cavaRing.requestPaint(); }
        }

        // Run while the panel exists; silence is just a flat ring.
        Component.onCompleted: if (cavaProc) cavaProc.running = true

        Process {
            id: cavaProc
            command: ["cava", "-p", art.cavaConfig]

            stdout: SplitParser {
                onRead: line => {
                    const values = line.split(";").map(Number).filter(value => !isNaN(value));
                    if (values.length === 0) return;
                    cavaRing.bars = values;
                    cavaRing.requestPaint();
                }
            }
        }
    }
}
