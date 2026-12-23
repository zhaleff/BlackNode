import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One cliphist entry: preview + copy / pin / delete.
M3Card {
    id: card

    required property string entry
    property bool pinned: false

    readonly property bool isImage: Cliphist.entryIsImage(card.entry)
    readonly property var dimensions: Cliphist.entryDimensions(card.entry)

    signal hovered(real sceneX, real sceneY)
    signal selectRequested()
    signal copyRequested()
    signal pinRequested()
    signal viewRequested()
    signal deleteRequested()

    MouseArea {
        parent: card
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        onPositionChanged: mouse => {
            const scene = mapToItem(null, mouse.x, mouse.y);
            card.hovered(scene.x, scene.y);
        }
        onClicked: {
            card.selectRequested();
            card.copyRequested();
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
            spacing: 8

            MaterialSymbol {
                text: card.isImage ? "image" : "text_fields"
                iconSize: 16
                color: Appearance.m3colors.m3primary
            }

            StyledText {
                Layout.fillWidth: true
                text: card.isImage
                    ? `Image · ${card.dimensions[0]}×${card.dimensions[1]}`
                    : "Text"
                font.pixelSize: 11
                font.weight: 600
                elide: Text.ElideRight
                color: Appearance.m3colors.m3onSurfaceVariant
            }

            StyledText {
                text: `#${Cliphist.entryId(card.entry)}`
                font.pixelSize: 10
                color: Appearance.m3colors.m3onSurfaceVariant
                opacity: 0.5
            }
        }

        CliphistImage {
            visible: card.isImage
            Layout.fillWidth: true
            entry: card.entry
            active: card.isImage
            maxWidth: card.width - 32
            maxHeight: 340
        }

        StyledText {
            visible: !card.isImage
            Layout.fillWidth: true
            text: Cliphist.entryText(card.entry)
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
            spacing: 8

            M3Button {
                label: "Copy"
                icon: "content_copy"
                variant: "filled"
                buttonHeight: 36
                iconSize: 16
                labelSize: 12
                onClicked: card.copyRequested()
            }

            M3IconButton {
                implicitWidth: 36
                implicitHeight: 36
                iconSize: 18
                variant: card.pinned ? "tonal" : "standard"
                icon: card.pinned ? "keep" : "push_pin"
                label: card.pinned ? "Unpin item" : "Pin item"
                onClicked: card.pinRequested()
            }

            M3IconButton {
                visible: !card.isImage
                implicitWidth: 36
                implicitHeight: 36
                iconSize: 18
                icon: "open_in_full"
                label: "View full text"
                onClicked: card.viewRequested()
            }

            Item { Layout.fillWidth: true }

            M3IconButton {
                implicitWidth: 36
                implicitHeight: 36
                iconSize: 18
                icon: "delete"
                label: "Delete item"
                onClicked: card.deleteRequested()
            }
        }
    }
}
