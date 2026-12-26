import qs.modules.common
import qs.modules.common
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

    Process {
        id: decodeProc
        command: ["bash", "-c",
            `mkdir -p ${Cliphist.shellQuote(Cliphist.cacheDir)}`
            + ` && { [ -f ${Cliphist.shellQuote(root.cachePath)} ]`
            + ` || cliphist decode ${Cliphist.entryId(root.entry)} > ${Cliphist.shellQuote(root.cachePath)}; }`]
        onExited: root.source = root.cachePath
    }

    Component.onCompleted: {
        if (root.active) decodeProc.running = true;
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

            Behavior on opacity {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.snappy
                }
            }
        }
    }
}
