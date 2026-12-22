import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bn.common
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    signal closeFinished()

    property int filterIndex: 0
    property string query: ""
    property string toast: ""
    property bool closing: false
    property bool ready: false

    readonly property bool pinMode: root.filterIndex === 3
    readonly property var filterItems: [
        { label: "All" },
        { label: "Text" },
        { label: "Images" },
        { label: "Pinned" }
    ]
    readonly property var filteredEntries: {
        const needle = root.query.trim().toLowerCase();
        let list = Cliphist.entries;
        if (root.filterIndex === 1) list = list.filter(entry => !Cliphist.entryIsImage(entry));
        if (root.filterIndex === 2) list = list.filter(entry => Cliphist.entryIsImage(entry));
        if (needle.length === 0) return list;
        return list.filter(entry => Cliphist.entryText(entry).toLowerCase().includes(needle));
    }
    readonly property var filteredPins: {
        const needle = root.query.trim().toLowerCase();
        if (needle.length === 0) return Cliphist.pins;
        return Cliphist.pins.filter(pin =>
            `${pin.preview} ${pin.path} ${pin.mime}`.toLowerCase().includes(needle));
    }
    readonly property int visibleCount: root.pinMode ? root.filteredPins.length : root.filteredEntries.length

    function requestClose() {
        if (root.closing) return;
        root.closing = true;
    }

    function flash(message) {
        root.toast = message;
        toastTimer.restart();
    }

    function scrollActive(direction) {
        const list = root.pinMode ? pinList : historyList;
        const limit = Math.max(0, list.contentHeight - list.height);
        list.contentY = Math.max(0, Math.min(limit, list.contentY + direction * 72));
    }

    visible: true
    color: "transparent"
    WlrLayershell.namespace: "quickshell:clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Component.onCompleted: readyTimer.start()

    Timer {
        id: readyTimer
        interval: 16
        onTriggered: root.ready = true
    }

    Timer {
        id: toastTimer
        interval: 1800
        onTriggered: root.toast = ""
    }

    PanelSurface {
        anchors.fill: parent
        opened: root.ready && !root.closing
        surfaceWidth: Math.min(parent.width - 64, 820)
        surfaceHeight: Math.min(parent.height - 100, 680)
        onCloseRequested: root.requestClose()
        onClosed: root.closeFinished()

        ColumnLayout {
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 12

            PanelHeader {
                title: "Clipboard"
                subtitle: `${root.visibleCount} ${root.visibleCount === 1 ? "item" : "items"}`
                icon: "content_paste"
                iconPoints: 7 // M3E Cookie7Sided

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "close"
                    label: "Close clipboard"
                    onClicked: root.requestClose()
                }
            }

            M3SearchField {
                Layout.fillWidth: true
                placeholder: "Search clipboard"
                onTextChanged: root.query = text
                onDownPressed: root.scrollActive(1)
                onUpPressed: root.scrollActive(-1)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                M3SegmentedButton {
                    items: root.filterItems
                    currentIndex: root.filterIndex
                    onSelected: index => root.filterIndex = index
                }

                Item { Layout.fillWidth: true }

                M3IconButton {
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "refresh"
                    label: "Refresh clipboard"
                    onClicked: Cliphist.refresh()
                }

                M3IconButton {
                    visible: !root.pinMode
                    implicitWidth: 40
                    implicitHeight: 40
                    icon: "delete_sweep"
                    label: "Wipe clipboard history"
                    onClicked: {
                        Cliphist.wipe();
                        root.flash("History wiped");
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: historyList
                    anchors.fill: parent
                    visible: !root.pinMode
                    clip: true
                    spacing: 10
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.filteredEntries
                    delegate: EntryCard {
                        width: ListView.view.width
                    }
                }

                ListView {
                    id: pinList
                    anchors.fill: parent
                    visible: root.pinMode
                    clip: true
                    spacing: 10
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.pinMode ? root.filteredPins : []
                    delegate: PinCard {
                        width: ListView.view.width
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width
                    visible: root.visibleCount === 0
                    spacing: 12

                    M3CookieBadge {
                        Layout.alignment: Qt.AlignHCenter
                        size: 64
                        points: 7
                        icon: root.pinMode ? "push_pin" : "content_paste_off"
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.trim().length > 0
                            ? "No matches"
                            : root.pinMode ? "Nothing pinned" : "Clipboard is empty"
                        font.pixelSize: 15
                        font.weight: 600
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.query.trim().length > 0
                            ? `Nothing matches “${root.query.trim()}”`
                            : root.pinMode
                                ? "Pin an item to keep it here"
                                : "Copy something and it will appear here"
                        font.pixelSize: 12
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }
        }

        Rectangle {
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: 20
            }
            z: 10
            implicitWidth: toastText.implicitWidth + 32
            implicitHeight: 40
            radius: 20
            color: Appearance.m3colors.m3inverseSurface
            opacity: root.toast.length > 0 ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation { duration: 160 }
            }

            StyledText {
                id: toastText
                anchors.centerIn: parent
                text: root.toast
                font.pixelSize: 12
                font.weight: 600
                color: Appearance.m3colors.m3inverseOnSurface
            }
        }
    }

    component EntryCard: M3Card {
        id: card
        required property string modelData

        readonly property bool isImage: Cliphist.entryIsImage(card.modelData)
        readonly property var dimensions: Cliphist.entryDimensions(card.modelData)

        ColumnLayout {
            id: cardContent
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
                    text: `#${Cliphist.entryId(card.modelData)}`
                    font.pixelSize: 10
                    color: Appearance.m3colors.m3onSurfaceVariant
                    opacity: 0.5
                }
            }

            CliphistImage {
                visible: card.isImage
                Layout.fillWidth: true
                entry: card.modelData
                active: card.isImage
                maxWidth: historyList.width - 32
                maxHeight: 340
            }

            StyledText {
                visible: !card.isImage
                Layout.fillWidth: true
                text: Cliphist.entryText(card.modelData)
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
                    onClicked: {
                        Cliphist.copy(card.modelData);
                        root.requestClose();
                    }
                }

                M3IconButton {
                    implicitWidth: 36
                    implicitHeight: 36
                    iconSize: 18
                    variant: "tonal"
                    icon: "push_pin"
                    label: "Pin item"
                    onClicked: {
                        Cliphist.pin(card.modelData);
                        root.flash("Pinned");
                    }
                }

                Item { Layout.fillWidth: true }

                M3IconButton {
                    implicitWidth: 36
                    implicitHeight: 36
                    iconSize: 18
                    icon: "delete"
                    label: "Delete item"
                    onClicked: {
                        Cliphist.deleteEntry(card.modelData);
                        root.flash("Deleted");
                    }
                }
            }
        }
    }

    component PinCard: M3Card {
        id: pinCard
        required property var modelData

        readonly property bool isImage: (pinCard.modelData.mime ?? "").startsWith("image/")

        ColumnLayout {
            id: pinContent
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
                    text: pinCard.isImage ? "image" : "text_fields"
                    iconSize: 16
                    color: Appearance.m3colors.m3primary
                }

                StyledText {
                    Layout.fillWidth: true
                    text: pinCard.isImage ? "Pinned image" : "Pinned text"
                    font.pixelSize: 11
                    font.weight: 600
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurfaceVariant
                }

                MaterialSymbol {
                    text: "push_pin"
                    iconSize: 14
                    color: Appearance.m3colors.m3primary
                }
            }

            Rectangle {
                visible: pinCard.isImage
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(340, width * pinImage.implicitHeight / Math.max(1, pinImage.implicitWidth))
                radius: 16
                color: Appearance.m3colors.m3surfaceContainerHighest
                clip: true

                Image {
                    id: pinImage
                    anchors.fill: parent
                    source: "file://" + pinCard.modelData.path
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
            }

            StyledText {
                visible: !pinCard.isImage
                Layout.fillWidth: true
                text: pinCard.modelData.preview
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
                    onClicked: {
                        Cliphist.copyPin(pinCard.modelData);
                        root.requestClose();
                    }
                }

                M3IconButton {
                    implicitWidth: 36
                    implicitHeight: 36
                    iconSize: 18
                    variant: "tonal"
                    icon: "keep_off"
                    label: "Unpin item"
                    onClicked: {
                        Cliphist.unpin(pinCard.modelData);
                        root.flash("Unpinned");
                    }
                }

                Item { Layout.fillWidth: true }
            }
        }
    }
}
