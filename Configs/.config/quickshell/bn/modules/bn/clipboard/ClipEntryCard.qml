import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One cliphist entry: height adapts to its content (full wrapped text or large
// aspect-preserving image), type icon at the top, action buttons on hover/select.
M3Card {
    id: card

    required property string entry
    property bool pinned: false

    readonly property bool isImage: Cliphist.entryIsImage(card.entry)
    readonly property var dimensions: Cliphist.entryDimensions(card.entry)
    readonly property bool showActions: hoverArea.containsMouse || card.selected
        || copyButton.hovered || pinButton.hovered || viewButton.hovered || deleteButton.hovered
    readonly property color contentColor: card.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurface
    readonly property color metaColor: card.selected
        ? Appearance.m3colors.m3onSecondaryContainer
        : Appearance.m3colors.m3onSurfaceVariant

    signal hovered(real sceneX, real sceneY)
    signal selectRequested()
    signal copyRequested()
    signal pinRequested()
    signal viewRequested()
    signal deleteRequested()

    Accessible.role: Accessible.ListItem
    Accessible.name: card.isImage
        ? `Image, ${card.dimensions[0]} by ${card.dimensions[1]}`
        : `Text: ${Cliphist.entryText(card.entry)}`
    Accessible.description: card.pinned ? "Pinned clipboard item" : "Clipboard item"

    MouseArea {
        id: hoverArea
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
            Layout.minimumHeight: 40
            spacing: 8

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                text: card.isImage ? "image" : "text_fields"
                iconSize: 18
                color: card.metaColor
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                visible: card.isImage
                text: `${card.dimensions[0]}×${card.dimensions[1]}`
                font.pixelSize: 12
                color: card.metaColor
            }

            Item { Layout.fillWidth: true }

            M3IconButton {
                id: copyButton
                implicitWidth: 40
                implicitHeight: 40
                iconSize: 20
                icon: "content_copy"
                label: "Copy item"
                foregroundColor: card.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : "transparent"
                opacity: card.showActions ? 1 : 0
                enabled: card.showActions
                onClicked: card.copyRequested()

                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            M3IconButton {
                id: pinButton
                implicitWidth: 40
                implicitHeight: 40
                iconSize: 20
                variant: card.pinned && !card.selected ? "tonal" : "standard"
                icon: card.pinned ? "keep" : "push_pin"
                label: card.pinned ? "Unpin item" : "Pin item"
                foregroundColor: card.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : "transparent"
                opacity: card.showActions ? 1 : 0
                enabled: card.showActions
                onClicked: card.pinRequested()

                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            M3IconButton {
                id: viewButton
                visible: !card.isImage
                implicitWidth: 40
                implicitHeight: 40
                iconSize: 20
                icon: "open_in_full"
                label: "View full text"
                foregroundColor: card.selected
                    ? Appearance.m3colors.m3onSecondaryContainer
                    : "transparent"
                opacity: card.showActions ? 1 : 0
                enabled: card.showActions
                onClicked: card.viewRequested()

                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            M3IconButton {
                id: deleteButton
                implicitWidth: 40
                implicitHeight: 40
                iconSize: 20
                icon: "delete"
                label: "Delete item"
                foregroundColor: Appearance.m3colors.m3error
                opacity: card.showActions ? 1 : 0
                enabled: card.showActions
                onClicked: card.deleteRequested()

                Behavior on opacity { NumberAnimation { duration: 120 } }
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
            font.pixelSize: 14
            lineHeight: 1.35
            wrapMode: Text.Wrap
            color: card.contentColor
        }
    }
}
