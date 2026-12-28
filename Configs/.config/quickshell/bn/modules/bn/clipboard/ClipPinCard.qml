import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One pinned clipboard item, stored as a file by the legacy pin action.
M3Card {
    id: pinCard

    required property var pin

    readonly property bool isImage: (pinCard.pin.mime ?? "").startsWith("image/")

    signal hovered(real sceneX, real sceneY)
    signal selectRequested()
    signal copyRequested()
    signal viewRequested()
    signal unpinRequested()

    MouseArea {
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
                }

                StyledText {
                    anchors.centerIn: parent
                    visible: pinImage.status === Image.Loading
                    text: "Loading image…"
                    font.pixelSize: 11
                    color: Appearance.m3colors.m3onSurfaceVariant
                }
            }
        }

        StyledText {
            visible: !pinCard.isImage
            Layout.fillWidth: true
            text: pinCard.pin.preview
            textFormat: Text.PlainText
            font.pixelSize: 13
            lineHeight: 1.35
            wrapMode: Text.Wrap
            maximumLineCount: 6
            elide: Text.ElideRight
            color: Appearance.m3colors.m3onSurface
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: "push_pin"
                iconSize: 15
                color: Appearance.m3colors.m3primary
                opacity: 0.85
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                text: "Pinned"
                font.pixelSize: 10
                font.weight: 600
                color: Appearance.m3colors.m3onSurfaceVariant
                opacity: 0.75
            }

            Item { Layout.fillWidth: true }

            M3IconButton {
                implicitWidth: 36
                implicitHeight: 36
                iconSize: 18
                icon: "content_copy"
                label: "Copy item"
                onClicked: pinCard.copyRequested()
            }

            M3IconButton {
                implicitWidth: 36
                implicitHeight: 36
                iconSize: 18
                variant: "tonal"
                icon: "keep_off"
                label: "Unpin item"
                onClicked: pinCard.unpinRequested()
            }

            M3IconButton {
                visible: !pinCard.isImage
                implicitWidth: 36
                implicitHeight: 36
                iconSize: 18
                icon: "open_in_full"
                label: "View full text"
                onClicked: pinCard.viewRequested()
            }
        }
    }
}
