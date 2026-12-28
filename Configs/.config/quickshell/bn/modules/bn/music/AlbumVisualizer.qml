import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick

/**
 * Album art inside a seven-point cookie whose silhouette spins while playing
 * and simply stops when paused. When no cover is ready, an M3E loading
 * indicator conveys the empty/loading state inside the same cookie.
 *
 * A cutout Canvas paints only outside the cookie with the card surface, so
 * the QML Image keeps its cover cached and no QSG layer grab or per-frame
 * image load is needed.
 */
Item {
    id: root

    // Kept for MusicPanel compatibility (unused).
    property string cavaConfig: ""

    implicitWidth: 200
    implicitHeight: 200

    property real angle: 0
    NumberAnimation on angle {
        from: 0
        to: 360
        duration: 18000
        loops: Animation.Infinite
        running: root.visible && Music.isPlaying
        easing.type: Easing.Linear
    }

    readonly property bool coverReady: cover.status === Image.Ready

    Rectangle {
        anchors.fill: parent
        color: root.coverReady
            ? Appearance.m3colors.m3surfaceContainerHighest
            : Appearance.withAlpha(Appearance.m3colors.m3primaryContainer, 0.35)
    }

    Image {
        id: cover
        anchors.fill: parent
        source: Music.artUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 512
        sourceSize.height: 512
        visible: root.coverReady
    }

    Item {
        id: loadingLogo
        anchors.centerIn: parent
        width: Math.round(root.width * 0.42)
        height: width
        visible: !root.coverReady
        opacity: visible ? 1 : 0
        scale: visible ? 1 : 0.8

        Behavior on opacity {
            NumberAnimation { duration: 220 }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 320
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.microBounce
            }
        }

        M3LoadingIndicator {
            anchors.fill: parent
            contained: true
            running: loadingLogo.visible
            size: loadingLogo.width
            containerColor: Appearance.m3colors.m3primaryContainer
            shapeColor: Appearance.m3colors.m3onPrimaryContainer
            label: "Loading album art"
        }
    }

    Canvas {
        id: cutout
        anchors.fill: parent
        antialiasing: true

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Component.onCompleted: requestPaint()

        Connections {
            target: root
            function onAngleChanged() { cutout.requestPaint(); }
        }
        Connections {
            target: Appearance.m3colors
            function onM3surfaceContainerChanged() { cutout.requestPaint(); }
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (width <= 0 || height <= 0) return;

            const cx = width / 2;
            const cy = height / 2;
            const rim = Math.min(width, height) / 2;
            const spin = root.angle * Math.PI / 180;
            const steps = 336;

            ctx.fillStyle = Appearance.m3colors.m3surfaceContainer;
            ctx.beginPath();
            // Outer rect counter-clockwise, cookie clockwise: the hole works
            // with both even-odd and non-zero fill rules.
            ctx.moveTo(0, 0);
            ctx.lineTo(0, height);
            ctx.lineTo(width, height);
            ctx.lineTo(width, 0);
            ctx.closePath();

            for (let i = 0; i <= steps; i++) {
                const t = i / steps * Math.PI * 2;
                // Seven-point cookie rotated by spin; cover stays upright.
                const ct = t - spin + Math.PI / 7;
                const bump = Math.pow(Math.abs(Math.cos(7 * ct / 2)), 1.5);
                const radius = (0.89 + 0.11 * bump) * rim;
                const x = cx + Math.cos(t) * radius;
                const y = cy + Math.sin(t) * radius;
                if (i === 0) ctx.moveTo(x, y);
                else ctx.lineTo(x, y);
            }
            ctx.closePath();
            ctx.fill();
        }
    }
}
