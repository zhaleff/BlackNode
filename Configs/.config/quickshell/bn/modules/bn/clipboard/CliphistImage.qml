import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import Quickshell
import Quickshell.Io

// Big, aspect-preserving preview for a cliphist image entry.
Item {
    id: root

    required property string entry
    property int maxWidth: 600
    property int maxHeight: 340

    readonly property var dimensions: Cliphist.entryDimensions(entry)
    readonly property int imageWidth: dimensions[0]
    readonly property int imageHeight: dimensions[1]
    readonly property real scale: root.imageWidth > 0 && root.imageHeight > 0
        ? Math.min(root.maxWidth / root.imageWidth, root.maxHeight / root.imageHeight)
        : 1
    readonly property string cachePath: Cliphist.imageCachePath(entry)

    implicitWidth: root.imageWidth > 0 ? root.imageWidth * root.scale : root.maxWidth
    implicitHeight: root.imageHeight > 0 ? root.imageHeight * root.scale : 200

    property bool active: true
    property string source: ""
    property bool loading: false
    property string error: ""

    function startDecode() {
        if (!root.active) return;
        root.error = "";
        root.source = "";
        root.loading = true;
        decodeProc.running = true;
    }

    onActiveChanged: {
        if (root.active && root.source.length === 0 && root.error.length === 0 && !decodeProc.running)
            root.startDecode();
    }

    Process {
        id: decodeProc
        command: ["bash", "-c",
            `mkdir -p ${Cliphist.shellQuote(Cliphist.cacheDir)}`
            + ` && { [ -f ${Cliphist.shellQuote(root.cachePath)} ]`
            + ` || cliphist decode ${Cliphist.entryId(root.entry)} > ${Cliphist.shellQuote(root.cachePath)}; }`]
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.loading = false;
                root.error = "Could not decode image";
                return;
            }
            root.source = root.cachePath;
        }
    }

    Component.onCompleted: {
        if (root.active) root.startDecode();
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: Appearance.m3colors.m3surfaceContainerHighest
        clip: true

        Image {
            id: previewImage
            anchors.fill: parent
            source: root.source.length > 0 ? "file://" + root.source : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            opacity: root.source.length > 0 && status === Image.Ready ? 1 : 0

            onStatusChanged: {
                if (status === Image.Ready) {
                    root.loading = false;
                    root.error = "";
                } else if (status === Image.Error) {
                    root.loading = false;
                    root.error = "Could not load image";
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.snappy
                }
            }
        }

        M3LoadingIndicator {
            anchors.centerIn: parent
            visible: root.loading && root.error.length === 0
            contained: true
            running: visible
            size: 44
            containerColor: Appearance.m3colors.m3primaryContainer
            shapeColor: Appearance.m3colors.m3onPrimaryContainer
            label: "Loading image"
        }

        StyledText {
            anchors.centerIn: parent
            visible: root.error.length > 0
            text: root.error
            font.pixelSize: 12
            color: Appearance.m3colors.m3onSurfaceVariant
        }
    }
}
