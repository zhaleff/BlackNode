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

    signal hovered(real sceneX, real sceneY)
    signal selectRequested()
    signal copyRequested()
    signal viewRequested()
    signal unpinRequested()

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
            spacing: 6

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: pinCard.isImage ? "image" : "push_pin"
                iconSize: 15
                color: pinCard.isImage ? Appearance.m3colors.m3onSurfaceVariant : Appearance.m3colors.m3primary
                opacity: pinCard.isImage ? 0.75 : 0.85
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
                id: copyButton
                implicitWidth: 32
                implicitHeight: 32
                iconSize: 17
                icon: "content_copy"
                label: "Copy item"
                opacity: pinCard.showActions ? 1 : 0
                enabled: pinCard.showActions
                onClicked: pinCard.copyRequested()

                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            M3IconButton {
                id: unpinButton
                implicitWidth: 32
                implicitHeight: 32
                iconSize: 17
                variant: "tonal"
                icon: "keep_off"
                label: "Unpin item"
                opacity: pinCard.showActions ? 1 : 0
                enabled: pinCard.showActions
                onClicked: pinCard.unpinRequested()

                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            M3IconButton {
                id: viewButton
                visible: !pinCard.isImage
                implicitWidth: 32
                implicitHeight: 32
                iconSize: 17
                icon: "open_in_full"
                label: "View full text"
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
            color: Appearance.m3colors.m3onSurface
        }
    }
}
