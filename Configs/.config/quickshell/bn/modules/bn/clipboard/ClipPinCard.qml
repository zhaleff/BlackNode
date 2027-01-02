import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One pinned clipboard item: content-adaptive height, pin indicator on top,
// actions revealed only on hover or selection.
M3Card {
    id: pinCard

    required property var pin

    readonly property bool isImage: (pinCard.pin.mime ?? "").startsWith("image/")
    readonly property bool showActions: hoverArea.containsMouse || pinCard.selected
        || copyButton.hovered || unpinButton.hovered || viewButton.hovered
    readonly property color contentColor: pinCard.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurface
    readonly property color metaColor: pinCard.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurfaceVariant

    signal hovered(real sceneX, real sceneY)
    signal selectRequested()
    signal copyRequested()
    signal viewRequested()
    signal unpinRequested()

    Accessible.role: Accessible.ListItem
    Accessible.name: pinCard.isImage
        ? "Pinned image"
        : `Pinned text: ${pinCard.pin.preview}`

    MouseArea {
        id: hoverArea
        parent: pinCard
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        onPositionChanged: mouse => {
            const scene = mapToItem(null, mouse.x, mouse.y);
            pinCard.hovered(scene.x, scene.y);
        }
        onClicked: {
            pinCard.selectRequested();
            pinCard.copyRequested();
        }
    }

    ColumnLayout {
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Layout.minimumHeight: 40
            spacing: 8

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: pinCard.isImage ? "image" : "keep"
                iconSize: 18
                color: pinCard.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : pinCard.isImage
                        ? Appearance.m3colors.m3onSurfaceVariant
                        : Appearance.m3colors.m3tertiary
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                text: "Pinned"
                font.pixelSize: 12
                font.weight: 600
                color: pinCard.metaColor
            }

            Item { Layout.fillWidth: true }

            M3IconButton {
                id: copyButton
                implicitWidth: 40
                implicitHeight: 40
                iconSize: 20
                icon: "content_copy"
                label: "Copy item"
                foregroundColor: pinCard.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : "transparent"
                opacity: pinCard.showActions ? 1 : 0
                enabled: pinCard.showActions
                onClicked: pinCard.copyRequested()

                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            M3IconButton {
                id: unpinButton
                implicitWidth: 40
                implicitHeight: 40
                iconSize: 20
                variant: pinCard.selected ? "standard" : "tonal"
                icon: "keep_off"
                label: "Unpin item"
                foregroundColor: pinCard.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : "transparent"
                opacity: pinCard.showActions ? 1 : 0
                enabled: pinCard.showActions
                onClicked: pinCard.unpinRequested()

                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            M3IconButton {
                id: viewButton
                visible: !pinCard.isImage
                implicitWidth: 40
                implicitHeight: 40
                iconSize: 20
                icon: "open_in_full"
                label: "View full text"
                foregroundColor: pinCard.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : "transparent"
                opacity: pinCard.showActions ? 1 : 0
                enabled: pinCard.showActions
                onClicked: pinCard.viewRequested()

                Behavior on opacity { NumberAnimation { duration: 120 } }
            }
        }

        Item {
            id: imageBox
            visible: pinCard.isImage
            Layout.fillWidth: true
            readonly property real availableW: Math.max(120, pinCard.width - 32)
            readonly property real aspect: pinImage.implicitWidth > 0 && pinImage.implicitHeight > 0
                ? pinImage.implicitHeight / pinImage.implicitWidth
                : 0.75
            implicitHeight: pinCard.isImage
                ? Math.round(Math.min(340, Math.max(120, availableW * aspect)))
                : 0

            Rectangle {
                anchors.fill: parent
                radius: 16
                color: Appearance.m3colors.m3surfaceContainerHighest
                clip: true

                Image {
                    id: pinImage
                    anchors.fill: parent
                    source: pinCard.isImage ? "file://" + pinCard.pin.path : ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    sourceSize.width: 1200
                    opacity: status === Image.Ready ? 1 : 0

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
                    visible: pinCard.isImage && pinImage.status === Image.Loading
                    contained: true
                    running: visible
                    size: 44
                    containerColor: Appearance.m3colors.m3primaryContainer
                    shapeColor: Appearance.m3colors.m3onPrimaryContainer
                    label: "Loading image"
                }

                StyledText {
                    anchors.centerIn: parent
                    visible: pinCard.isImage && pinImage.status === Image.Error
                    text: "Could not load image"
                    font.pixelSize: 12
                    color: Appearance.m3colors.m3onSurfaceVariant
                }
            }
        }

        StyledText {
            visible: !pinCard.isImage
            Layout.fillWidth: true
            text: pinCard.pin.preview
            textFormat: Text.PlainText
            font.pixelSize: 14
            lineHeight: 1.35
            wrapMode: Text.Wrap
            color: pinCard.contentColor
        }
    }
}
